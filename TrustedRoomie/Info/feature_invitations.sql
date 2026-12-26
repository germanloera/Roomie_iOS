-- Invitaciones: el titular invita desde el chat y la persona invitada acepta o rechaza.
-- Copia de docs/sql/invitations.sql del proyecto Android (Roomies): las dos apps usan estas funciones.
-- Se puede ejecutar más de una vez. Requiere chat_realtime.sql y fix_house_occupants_policies.sql
-- (proyecto TrustedRoomie): sin el segundo, cualquiera puede agregarse a una casa sin invitación.
-- Los clientes solo leen invitations: escriben send_invitation() y respond_invitation().

begin;

-- 1. Permisos: cada quien lee las que envió o recibió
revoke insert, update, delete on roomies.invitations from anon, authenticated;
revoke select on roomies.invitations from anon;
grant select on roomies.invitations to authenticated;
alter table roomies.invitations enable row level security;

drop policy if exists "Titular or recipient reads invitations" on roomies.invitations;
create policy "Titular or recipient reads invitations" on roomies.invitations
  for select to authenticated
  using ((select auth.uid()) in (titular_user_id, recipient_user_id));

-- Versión anterior, solo de iOS, con otros parámetros
drop function if exists roomies.send_invitation(uuid, date, text, numeric, numeric, smallint, smallint);

-- 2. Enviar: solo el titular del anuncio, a la otra persona de ese chat
create or replace function roomies.send_invitation(
  p_chat_id uuid, p_move_in_date date, p_message text, p_monthly_price numeric,
  p_deposit numeric, p_minimum_stay_months int, p_payment_due_day int)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_me uuid := auth.uid();
  v_listing uuid;
  v_recipient uuid;
  v_id uuid;
begin
  if v_me is null then raise exception 'not_authenticated'; end if;

  select l.id, o.user_id into v_listing, v_recipient
  from roomies.chats c
  join roomies.listings l on l.id = c.listing_id and l.titular_user_id = v_me
  join roomies.properties p on p.id = l.property_id and p.titular_user_id = v_me
  join roomies.chat_participants me on me.chat_id = c.id and me.user_id = v_me
  join roomies.chat_participants o on o.chat_id = c.id and o.user_id <> v_me
  where c.id = p_chat_id and not c.is_group;
  if not found then raise exception 'not_allowed'; end if;

  -- Un día de margen: la base usa UTC y el teléfono puede ir un día atrás
  if p_move_in_date is null or p_move_in_date < current_date - 1
     or coalesce(p_monthly_price, 0) <= 0 or p_deposit is null or p_deposit < 0
     or coalesce(p_minimum_stay_months, 0) not between 1 and 60
     or coalesce(p_payment_due_day, 0) not between 1 and 28
     or length(coalesce(p_message, '')) > 1000 then
    raise exception 'invalid_terms';
  end if;

  -- Un doble toque no crea dos invitaciones
  perform pg_advisory_xact_lock(hashtextextended(v_listing::text || v_recipient::text, 1));
  if exists (select 1 from roomies.invitations
             where listing_id = v_listing and recipient_user_id = v_recipient
               and status = 'pendiente') then
    raise exception 'invitation_pending';
  end if;

  insert into roomies.invitations (listing_id, titular_user_id, recipient_user_id,
    proposed_move_in_date, welcome_message, agreed_monthly_price, agreed_deposit,
    agreed_minimum_stay_months, agreed_payment_due_day)
  values (v_listing, v_me, v_recipient, p_move_in_date, btrim(coalesce(p_message, '')),
    p_monthly_price, p_deposit, p_minimum_stay_months, p_payment_due_day)
  returning id into v_id;

  update roomies.applications set status = 'invitado', updated_at = now()
  where listing_id = v_listing and applicant_user_id = v_recipient;

  return v_id;
end $$;

-- 3. Responder: al aceptar, la persona entra a la propiedad y pasa a ser inquilino
create or replace function roomies.respond_invitation(p_invitation_id uuid, p_accept boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_me uuid := auth.uid();
  v_inv roomies.invitations;
  v_property uuid;
begin
  if v_me is null then raise exception 'not_authenticated'; end if;
  if p_accept is null then raise exception 'invalid_answer'; end if;

  -- Bloquea al usuario: no puede aceptar dos invitaciones a la vez
  perform 1 from roomies.users where id = v_me for update;

  select * into v_inv from roomies.invitations
  where id = p_invitation_id and recipient_user_id = v_me and status = 'pendiente'
  for update;
  if not found then raise exception 'invitation_not_pending'; end if;

  if p_accept then
    select p.id into v_property
    from roomies.listings l
    join roomies.properties p on p.id = l.property_id
    where l.id = v_inv.listing_id and p.titular_user_id = v_inv.titular_user_id;
    if not found then raise exception 'invitation_not_pending'; end if;

    -- La app supone que cada usuario vive en una sola propiedad
    if exists (select 1 from roomies.house_occupants
               where user_id = v_me and status in ('activo', 'salida_propuesta')) then
      raise exception 'already_housed';
    end if;

    -- El conflicto es de alguien que ya vivió aquí y regresa
    -- El rol es el valor por defecto de la columna, que siempre es el de inquilino
    insert into roomies.house_occupants (property_id, user_id, status, joined_at)
    values (v_property, v_me, 'activo', v_inv.proposed_move_in_date)
    on conflict (property_id, user_id) do update
      set role = default, status = excluded.status, joined_at = excluded.joined_at,
          exit_date = null, exit_reason = null;

    update roomies.users set role = 'TENANT' where id = v_me and role <> 'LEASEHOLDER';
  end if;

  update roomies.invitations
  set status = case when p_accept then 'aceptada' else 'rechazada' end::roomies.invitation_status,
      responded_at = now(), updated_at = now()
  where id = v_inv.id;

  update roomies.applications
  set status = case when p_accept then 'aceptado' else 'contactado' end::roomies.application_status,
      updated_at = now()
  where listing_id = v_inv.listing_id and applicant_user_id = v_me;
end $$;

revoke execute on function
  roomies.send_invitation(uuid, date, text, numeric, numeric, int, int),
  roomies.respond_invitation(uuid, boolean) from public, anon;
grant execute on function
  roomies.send_invitation(uuid, date, text, numeric, numeric, int, int),
  roomies.respond_invitation(uuid, boolean) to authenticated;

commit;
notify pgrst, 'reload schema';

-- ─── Verificación ────────────────────────────────────────────────────────────
-- Las políticas se suman (OR): si sale otra más abierta, deja leer invitaciones ajenas.
select policyname, cmd, roles, qual from pg_policies
where schemaname = 'roomies' and tablename = 'invitations';
-- Debe salir solo "Titular can add self as occupant".
select policyname, with_check from pg_policies
where schemaname = 'roomies' and tablename = 'house_occupants' and cmd = 'INSERT';
-- El valor por defecto debe ser el de inquilino, nunca LEASEHOLDER: es el rol de quien acepta.
select column_default from information_schema.columns
where table_schema = 'roomies' and table_name = 'house_occupants' and column_name = 'role';
