-- Estructura del esquema roomies (sin datos). Generado con export_schema.sql

CREATE SCHEMA IF NOT EXISTS roomies;
SET check_function_bodies = false;

-- ---------- Tipos enum ----------

CREATE TYPE roomies.application_status AS ENUM (
    'contactado',
    'invitado',
    'declinado',
    'aceptado'
);

CREATE TYPE roomies.exit_initiator AS ENUM (
    'inquilino',
    'titular'
);

CREATE TYPE roomies.exit_request_status AS ENUM (
    'pendiente',
    'acordada',
    'cancelada'
);

CREATE TYPE roomies.incident_category AS ENUM (
    'Accidente',
    'Multa',
    'Mantenimiento',
    'Servicio nuevo'
);

CREATE TYPE roomies.incident_frequency AS ENUM (
    'semanal',
    'mensual'
);

CREATE TYPE roomies.incident_payment_mode AS ENUM (
    'ninguno',
    'unico',
    'recurrente'
);

CREATE TYPE roomies.incident_status AS ENUM (
    'abierto',
    'resuelto'
);

CREATE TYPE roomies.invitation_status AS ENUM (
    'pendiente',
    'aceptada',
    'rechazada'
);

CREATE TYPE roomies.listing_status AS ENUM (
    'disponible',
    'pendiente',
    'oculto'
);

CREATE TYPE roomies.notification_kind AS ENUM (
    'chat',
    'invite',
    'reject',
    'pay',
    'task',
    'cost',
    'exit',
    'event',
    'review',
    'incident',
    'general'
);

CREATE TYPE roomies.occupant_role AS ENUM (
    'REGISTERED',
    'TENANT',
    'LEASEHOLDER',
    'NEW'
);

CREATE TYPE roomies.occupant_status AS ENUM (
    'activo',
    'salida_propuesta',
    'finalizado'
);

CREATE TYPE roomies.payment_share_status AS ENUM (
    'pendiente',
    'falta_titular',
    'falta_inquilino',
    'validado'
);

CREATE TYPE roomies.price_proposal_status AS ENUM (
    'en_negociacion',
    'aceptada',
    'cancelada'
);

CREATE TYPE roomies.price_response_action AS ENUM (
    'aceptado',
    'aclaracion_solicitada'
);

CREATE TYPE roomies.review_target_type AS ENUM (
    'titular',
    'lugar',
    'inquilino'
);

CREATE TYPE roomies.user_role AS ENUM (
    'NEW',
    'REGISTERED',
    'TENANT',
    'LEASEHOLDER'
);

-- ---------- Tablas ----------

CREATE TABLE roomies.applications (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    listing_id uuid NOT NULL,
    applicant_user_id uuid NOT NULL,
    status roomies.application_status DEFAULT 'contactado'::roomies.application_status NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.chat_messages (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    chat_id uuid NOT NULL,
    sender_user_id uuid NOT NULL,
    text text NOT NULL,
    sent_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.chat_participants (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    chat_id uuid NOT NULL,
    user_id uuid NOT NULL,
    joined_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_read_at timestamp with time zone
);

CREATE TABLE roomies.chats (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid,
    listing_id uuid,
    is_group boolean DEFAULT false NOT NULL,
    name character varying(120),
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    user_id uuid
);

CREATE TABLE roomies.declined_applications (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    application_id uuid,
    listing_id uuid NOT NULL,
    titular_user_id uuid NOT NULL,
    applicant_user_id uuid NOT NULL,
    reason_notice text NOT NULL,
    declined_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.device_tokens (
    token text NOT NULL,
    user_id uuid NOT NULL,
    platform text DEFAULT 'android'::text NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.emergency_contacts (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    name character varying(120) NOT NULL,
    relation character varying(60) NOT NULL,
    phone character varying(30) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.events (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    created_by_user_id uuid NOT NULL,
    title character varying(150) NOT NULL,
    event_date date NOT NULL,
    event_time character varying(30) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    is_completed boolean DEFAULT false NOT NULL
);

CREATE TABLE roomies.exit_requests (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    tenant_user_id uuid NOT NULL,
    initiated_by roomies.exit_initiator NOT NULL,
    reason text NOT NULL,
    proposed_date date,
    tenant_accepted boolean DEFAULT false NOT NULL,
    titular_accepted boolean DEFAULT false NOT NULL,
    status roomies.exit_request_status DEFAULT 'pendiente'::roomies.exit_request_status NOT NULL,
    confirmed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.house_occupants (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role roomies.occupant_role DEFAULT 'TENANT'::roomies.occupant_role NOT NULL,
    status roomies.occupant_status DEFAULT 'activo'::roomies.occupant_status NOT NULL,
    joined_at date DEFAULT CURRENT_DATE NOT NULL,
    exit_date date,
    exit_reason text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.incidents (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    reported_by_user_id uuid NOT NULL,
    title character varying(150) NOT NULL,
    category roomies.incident_category NOT NULL,
    description text NOT NULL,
    status roomies.incident_status DEFAULT 'abierto'::roomies.incident_status NOT NULL,
    payment_mode roomies.incident_payment_mode DEFAULT 'ninguno'::roomies.incident_payment_mode NOT NULL,
    amount numeric(12,2),
    due_date date,
    frequency roomies.incident_frequency,
    occurrences smallint,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.invitations (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    listing_id uuid NOT NULL,
    titular_user_id uuid NOT NULL,
    recipient_user_id uuid NOT NULL,
    proposed_move_in_date date NOT NULL,
    welcome_message text NOT NULL,
    agreed_monthly_price numeric(12,2) NOT NULL,
    agreed_deposit numeric(12,2) NOT NULL,
    agreed_minimum_stay_months smallint DEFAULT 6 NOT NULL,
    agreed_payment_due_day smallint DEFAULT 5 NOT NULL,
    status roomies.invitation_status DEFAULT 'pendiente'::roomies.invitation_status NOT NULL,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.listing_amenities (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    listing_id uuid NOT NULL,
    name character varying(100) NOT NULL
);

CREATE TABLE roomies.listing_nearby_places (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    listing_id uuid NOT NULL,
    place_description character varying(150) NOT NULL
);

CREATE TABLE roomies.listing_photos (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    listing_id uuid NOT NULL,
    photo_url text NOT NULL,
    display_order smallint DEFAULT 1 NOT NULL,
    is_cover boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.listing_rules (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    listing_id uuid NOT NULL,
    rule_text character varying(255) NOT NULL,
    display_order smallint DEFAULT 1 NOT NULL
);

CREATE TABLE roomies.listing_shared_services (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    listing_id uuid NOT NULL,
    name character varying(100) NOT NULL,
    amount numeric(12,2) NOT NULL
);

CREATE TABLE roomies.listings (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    titular_user_id uuid NOT NULL,
    title character varying(180) NOT NULL,
    price numeric(12,2),
    currency text,
    size_description text,
    rooms_count smallint DEFAULT 3,
    status roomies.listing_status DEFAULT 'disponible'::roomies.listing_status,
    map_x smallint,
    map_y smallint,
    hue smallint DEFAULT 150,
    cover_photo_url text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.notifications (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    kind roomies.notification_kind NOT NULL,
    title character varying(150) NOT NULL,
    subtitle character varying(255) NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    target_screen character varying(50),
    target_params jsonb,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.price_change_proposal_responses (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    proposal_id uuid NOT NULL,
    user_id uuid NOT NULL,
    action roomies.price_response_action NOT NULL,
    note text,
    responded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.price_change_proposals (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    shared_payment_id uuid NOT NULL,
    proposed_by_user_id uuid NOT NULL,
    current_total numeric(12,2) NOT NULL,
    proposed_total numeric(12,2) NOT NULL,
    round_number smallint DEFAULT 1 NOT NULL,
    comment text,
    evidence_url text,
    status roomies.price_proposal_status DEFAULT 'en_negociacion'::roomies.price_proposal_status NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.properties (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    titular_user_id uuid NOT NULL,
    name character varying(150) NOT NULL,
    exact_address character varying(255) NOT NULL,
    zone character varying(120),
    city character varying(80) NOT NULL,
    country_code character varying(2) DEFAULT 'mx'::character varying NOT NULL,
    latitude numeric(10,7),
    longitude numeric(10,7),
    owner_lives_in_property boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    state text,
    address2 text,
    zip text
);

CREATE TABLE roomies.reviews (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    target_type roomies.review_target_type NOT NULL,
    target_user_id uuid,
    stars smallint NOT NULL,
    comment text NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.shared_payment_shares (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    shared_payment_id uuid NOT NULL,
    user_id uuid NOT NULL,
    amount numeric(12,2) NOT NULL,
    tenant_confirmed boolean DEFAULT false NOT NULL,
    titular_confirmed boolean DEFAULT false NOT NULL,
    evidence_url text,
    evidence_file_name character varying(150),
    status roomies.payment_share_status DEFAULT 'pendiente'::roomies.payment_share_status NOT NULL,
    tenant_reported_at timestamp with time zone,
    titular_confirmed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.shared_payments (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    created_by_user_id uuid NOT NULL,
    name character varying(120) NOT NULL,
    total_amount numeric(12,2) NOT NULL,
    due_date date NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.tasks (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    property_id uuid NOT NULL,
    title character varying(150) NOT NULL,
    assigned_to_user_id uuid NOT NULL,
    done boolean DEFAULT false NOT NULL,
    done_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.tenant_residence_history (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    property_name character varying(150) NOT NULL,
    zone character varying(120) NOT NULL,
    period character varying(100) NOT NULL,
    exit_reason text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE roomies.users (
    id uuid DEFAULT auth.uid() NOT NULL,
    email character varying(255) NOT NULL,
    password_hash character varying(255),
    name character varying(120) NOT NULL,
    nickname character varying(60),
    phone character varying(30),
    role roomies.user_role DEFAULT 'REGISTERED'::roomies.user_role NOT NULL,
    verified boolean DEFAULT false NOT NULL,
    contact_visible boolean DEFAULT false NOT NULL,
    push_notifications_enabled boolean DEFAULT true NOT NULL,
    email_notifications_enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- ---------- Funciones ----------

CREATE OR REPLACE FUNCTION roomies.dispatch_push()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_url text;
    v_secret text;
    v_jwt text;
    v_headers jsonb;
    v_batch jsonb;
BEGIN
    SELECT decrypted_secret INTO v_url FROM vault.decrypted_secrets WHERE name = 'push_function_url';
    SELECT decrypted_secret INTO v_secret FROM vault.decrypted_secrets WHERE name = 'push_webhook_secret';
    -- Opcional: solo si el contenedor functions verifica JWT.
    SELECT decrypted_secret INTO v_jwt FROM vault.decrypted_secrets WHERE name = 'push_function_jwt';

    IF v_url IS NULL OR v_secret IS NULL THEN
        RAISE WARNING 'Push sin configurar: faltan push_function_url o push_webhook_secret en Vault';
        RETURN NULL;
    END IF;

    v_headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', v_secret);
    IF v_jwt IS NOT NULL THEN
        v_headers := v_headers || jsonb_build_object('Authorization', 'Bearer ' || v_jwt);
    END IF;

    FOR v_batch IN
        SELECT jsonb_agg(to_jsonb(n) - 'position')
        FROM (SELECT *, row_number() OVER () AS position FROM inserted) n
        GROUP BY (n.position - 1) / 100
    LOOP
        PERFORM net.http_post(
            url := v_url,
            body := jsonb_build_object('notifications', v_batch),
            headers := v_headers,
            timeout_milliseconds := 30000
        );
    END LOOP;

    RETURN NULL;
EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'No se pudo enviar el push: %', SQLERRM;
    RETURN NULL;
END;
$function$;

CREATE OR REPLACE FUNCTION roomies.get_my_chats()
 RETURNS TABLE(chat_id uuid, listing_id uuid, listing_title text, listing_zone text, listing_city text, listing_status text, other_user_id uuid, other_name text, last_message text, last_message_at timestamp with time zone, unread_count bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select c.id, c.listing_id, l.title::text, p.zone::text, p.city::text, l.status::text,
         u.id, coalesce(nullif(btrim(u.nickname), ''), u.name)::text,
         m.text, m.sent_at,
         (select count(*) from roomies.chat_messages x
          where x.chat_id = c.id and x.sender_user_id <> me.user_id
            and x.sent_at > coalesce(me.last_read_at, '-infinity'::timestamptz))
  from roomies.chat_participants me
  join roomies.chats c on c.id = me.chat_id and not c.is_group
  join roomies.chat_participants o on o.chat_id = c.id and o.user_id <> me.user_id
  join roomies.users u on u.id = o.user_id
  left join roomies.listings l on l.id = c.listing_id
  left join roomies.properties p on p.id = l.property_id
  left join lateral (select text, sent_at from roomies.chat_messages
                     where chat_id = c.id order by sent_at desc limit 1) m on true
  where me.user_id = (select auth.uid())
  order by coalesce(m.sent_at, c.created_at) desc;
$function$;

CREATE OR REPLACE FUNCTION roomies.handle_new_roomies_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
    if new.raw_user_meta_data ->> 'app' = 'roomies' then
        insert into roomies.users (id, email, name)
        values (new.id, new.email, new.raw_user_meta_data ->> 'name');

        insert into roomies.emergency_contacts (user_id, name, relation, phone)
        values (new.id, '', '', '');

        insert into roomies.emergency_contacts (user_id, name, relation, phone)
        values (new.id, '', '', '');
    end if;

    return new;
end;
$function$;

CREATE OR REPLACE FUNCTION roomies.is_chat_participant(p_chat_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from roomies.chat_participants
                 where chat_id = p_chat_id and user_id = (select auth.uid()));
$function$;

CREATE OR REPLACE FUNCTION roomies.mark_chat_read(p_chat_id uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  update roomies.chat_participants set last_read_at = now()
  where chat_id = p_chat_id and user_id = (select auth.uid());
$function$;

CREATE OR REPLACE FUNCTION roomies.notify_all(p_kind roomies.notification_kind, p_title text, p_subtitle text, p_screen text DEFAULT NULL::text, p_params jsonb DEFAULT NULL::jsonb)
 RETURNS integer
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT roomies.notify_users(
        (SELECT array_agg(id) FROM roomies.users), p_kind, p_title, p_subtitle, p_screen, p_params);
$function$;

CREATE OR REPLACE FUNCTION roomies.notify_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor text;
    v_name text;
    v_titular uuid;
BEGIN
    CASE TG_TABLE_NAME

    WHEN 'chat_messages' THEN
        SELECT coalesce(nullif(nickname, ''), name) INTO v_actor
        FROM roomies.users WHERE id = NEW.sender_user_id;

        PERFORM roomies.notify_users(
            ARRAY(SELECT user_id FROM roomies.chat_participants
                  WHERE chat_id = NEW.chat_id AND user_id <> NEW.sender_user_id),
            'chat', coalesce(v_actor, 'Nuevo mensaje'), NEW.text,
            'chat', jsonb_build_object('chat_id', NEW.chat_id));

    WHEN 'invitations' THEN
        SELECT title INTO v_name FROM roomies.listings WHERE id = NEW.listing_id;

        IF TG_OP = 'INSERT' THEN
            PERFORM roomies.notify_user(NEW.recipient_user_id, 'invite',
                'Tienes una invitación', coalesce(v_name, NEW.welcome_message),
                'inbox', jsonb_build_object('invitation_id', NEW.id, 'listing_id', NEW.listing_id));
        ELSIF NEW.status IS DISTINCT FROM OLD.status AND NEW.status::text = 'aceptada' THEN
            PERFORM roomies.notify_user(NEW.titular_user_id, 'invite',
                'Aceptaron tu invitación', coalesce(v_name, ''),
                'roomies', jsonb_build_object('invitation_id', NEW.id));
        ELSIF NEW.status IS DISTINCT FROM OLD.status AND NEW.status::text = 'rechazada' THEN
            PERFORM roomies.notify_user(NEW.titular_user_id, 'reject',
                'Rechazaron tu invitación', coalesce(v_name, ''),
                'inbox', jsonb_build_object('invitation_id', NEW.id));
        END IF;

    WHEN 'declined_applications' THEN
        PERFORM roomies.notify_user(NEW.applicant_user_id, 'reject',
            'Tu solicitud no fue aceptada', NEW.reason_notice,
            'listing', jsonb_build_object('listing_id', NEW.listing_id));

    WHEN 'shared_payment_shares' THEN
        SELECT sp.name, p.titular_user_id INTO v_name, v_titular
        FROM roomies.shared_payments sp
        JOIN roomies.properties p ON p.id = sp.property_id
        WHERE sp.id = NEW.shared_payment_id;

        IF TG_OP = 'INSERT' THEN
            PERFORM roomies.notify_user(NEW.user_id, 'pay',
                'Nuevo pago: ' || v_name, 'Te corresponden $' || NEW.amount,
                'payments', jsonb_build_object('payment_id', NEW.shared_payment_id));
        ELSE
            IF NEW.tenant_confirmed AND NOT OLD.tenant_confirmed THEN
                PERFORM roomies.notify_user(v_titular, 'pay',
                    'Pago por confirmar', v_name || ' · $' || NEW.amount,
                    'payments', jsonb_build_object('payment_id', NEW.shared_payment_id));
            END IF;
            IF NEW.titular_confirmed AND NOT OLD.titular_confirmed THEN
                PERFORM roomies.notify_user(NEW.user_id, 'pay',
                    'Pago confirmado', v_name || ' · $' || NEW.amount,
                    'payments', jsonb_build_object('payment_id', NEW.shared_payment_id));
            END IF;
        END IF;

    WHEN 'price_change_proposals' THEN
        SELECT name INTO v_name FROM roomies.shared_payments WHERE id = NEW.shared_payment_id;

        PERFORM roomies.notify_users(
            ARRAY(SELECT user_id FROM roomies.shared_payment_shares
                  WHERE shared_payment_id = NEW.shared_payment_id
                    AND user_id <> NEW.proposed_by_user_id),
            'cost', 'Propuesta de cambio de precio',
            v_name || ': $' || NEW.current_total || ' → $' || NEW.proposed_total,
            'payments', jsonb_build_object('payment_id', NEW.shared_payment_id));

    WHEN 'incidents' THEN
        PERFORM roomies.notify_users(
            array_remove(roomies.property_member_ids(NEW.property_id), NEW.reported_by_user_id),
            'incident', 'Nuevo incidente: ' || NEW.title, NEW.description,
            'incidents', jsonb_build_object('incident_id', NEW.id));

    WHEN 'events' THEN
        PERFORM roomies.notify_users(
            array_remove(roomies.property_member_ids(NEW.property_id), NEW.created_by_user_id),
            'event', 'Nuevo evento: ' || NEW.title,
            to_char(NEW.event_date, 'DD/MM/YYYY') || ' · ' || NEW.event_time,
            'planner', jsonb_build_object('event_id', NEW.id));

    WHEN 'tasks' THEN
        IF TG_OP = 'INSERT' OR NEW.assigned_to_user_id IS DISTINCT FROM OLD.assigned_to_user_id THEN
            PERFORM roomies.notify_user(NEW.assigned_to_user_id, 'task',
                'Te asignaron una tarea', NEW.title,
                'planner', jsonb_build_object('task_id', NEW.id));
        END IF;

    WHEN 'exit_requests' THEN
        SELECT titular_user_id, name INTO v_titular, v_name
        FROM roomies.properties WHERE id = NEW.property_id;

        IF TG_OP = 'INSERT' THEN
            PERFORM roomies.notify_users(ARRAY[NEW.tenant_user_id, v_titular], 'exit',
                'Solicitud de salida', v_name,
                'roomies', jsonb_build_object('exit_request_id', NEW.id));
        ELSIF NEW.status IS DISTINCT FROM OLD.status THEN
            PERFORM roomies.notify_users(ARRAY[NEW.tenant_user_id, v_titular], 'exit',
                'Solicitud de salida ' || NEW.status, v_name,
                'roomies', jsonb_build_object('exit_request_id', NEW.id));
        END IF;

    END CASE;

    RETURN NULL;
EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'No se pudo crear el aviso de %: %', TG_TABLE_NAME, SQLERRM;
    RETURN NULL;
END;
$function$;

CREATE OR REPLACE FUNCTION roomies.notify_property(p_property_id uuid, p_kind roomies.notification_kind, p_title text, p_subtitle text, p_screen text DEFAULT NULL::text, p_params jsonb DEFAULT NULL::jsonb)
 RETURNS integer
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT roomies.notify_users(
        roomies.property_member_ids(p_property_id), p_kind, p_title, p_subtitle, p_screen, p_params);
$function$;

CREATE OR REPLACE FUNCTION roomies.notify_user(p_user_id uuid, p_kind roomies.notification_kind, p_title text, p_subtitle text, p_screen text DEFAULT NULL::text, p_params jsonb DEFAULT NULL::jsonb)
 RETURNS integer
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT roomies.notify_users(ARRAY[p_user_id], p_kind, p_title, p_subtitle, p_screen, p_params);
$function$;

CREATE OR REPLACE FUNCTION roomies.notify_users(p_user_ids uuid[], p_kind roomies.notification_kind, p_title text, p_subtitle text, p_screen text DEFAULT NULL::text, p_params jsonb DEFAULT NULL::jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_params jsonb;
    v_count integer;
BEGIN
    SELECT jsonb_object_agg(key, value) INTO v_params
    FROM jsonb_each_text(coalesce(p_params, '{}'::jsonb))
    WHERE value IS NOT NULL;

    INSERT INTO roomies.notifications (user_id, kind, title, subtitle, target_screen, target_params)
    SELECT u.id, p_kind, left(p_title, 150), left(p_subtitle, 255), p_screen, v_params
    FROM roomies.users u
    WHERE u.id = ANY (p_user_ids)
      AND u.id IS DISTINCT FROM auth.uid();

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$function$;

CREATE OR REPLACE FUNCTION roomies.property_member_ids(p_property_id uuid)
 RETURNS uuid[]
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT array_agg(id) FROM (
        SELECT titular_user_id AS id FROM roomies.properties WHERE id = p_property_id
        UNION
        SELECT user_id FROM roomies.house_occupants
        WHERE property_id = p_property_id AND status::text <> 'finalizado'
    ) members;
$function$;

CREATE OR REPLACE FUNCTION roomies.register_device_token(p_token text, p_platform text DEFAULT 'android'::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'No hay una sesión activa';
    END IF;

    INSERT INTO roomies.device_tokens (token, user_id, platform)
    VALUES (p_token, auth.uid(), p_platform)
    ON CONFLICT (token) DO UPDATE
        SET user_id = excluded.user_id,
            platform = excluded.platform,
            updated_at = CURRENT_TIMESTAMP;
END;
$function$;

CREATE OR REPLACE FUNCTION roomies.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION roomies.start_listing_chat(p_listing_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_me uuid := auth.uid();
  v_listing roomies.listings;
  v_chat uuid;
begin
  if v_me is null then raise exception 'not_authenticated'; end if;
  select * into v_listing from roomies.listings where id = p_listing_id;
  if not found then raise exception 'listing_not_found'; end if;
  if v_listing.titular_user_id = v_me then raise exception 'own_listing'; end if;

  -- Un doble toque no crea dos chats
  perform pg_advisory_xact_lock(hashtextextended(p_listing_id::text || v_me::text, 0));

  select c.id into v_chat
  from roomies.chats c
  join roomies.chat_participants a on a.chat_id = c.id and a.user_id = v_me
  join roomies.chat_participants b on b.chat_id = c.id and b.user_id = v_listing.titular_user_id
  where c.listing_id = p_listing_id and not c.is_group
  limit 1;

  if v_chat is null then
    if v_listing.status is distinct from 'disponible'::roomies.listing_status then
      raise exception 'listing_unavailable';
    end if;
    insert into roomies.chats (listing_id, property_id)
    values (p_listing_id, v_listing.property_id) returning id into v_chat;
    insert into roomies.chat_participants (chat_id, user_id)
    values (v_chat, v_me), (v_chat, v_listing.titular_user_id);
  end if;

  insert into roomies.applications (listing_id, applicant_user_id)
  values (p_listing_id, v_me)
  on conflict (listing_id, applicant_user_id) do nothing;

  return v_chat;
end $function$;

CREATE OR REPLACE FUNCTION roomies.sync_payment_share_status()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.tenant_confirmed = true AND NEW.titular_confirmed = true THEN
        NEW.status = 'validado';
    ELSIF NEW.tenant_confirmed = true AND NEW.titular_confirmed = false THEN
        NEW.status = 'falta_titular';
    ELSIF NEW.tenant_confirmed = false AND NEW.titular_confirmed = true THEN
        NEW.status = 'falta_inquilino';
    ELSE
        NEW.status = 'pendiente';
    END IF;
    RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION roomies.unregister_device_token(p_token text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
    DELETE FROM roomies.device_tokens WHERE token = p_token AND user_id = auth.uid();
$function$;

-- ---------- Llaves primarias, unicas y checks ----------

ALTER TABLE ONLY roomies.applications ADD CONSTRAINT applications_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.applications ADD CONSTRAINT uq_listing_applicant UNIQUE (listing_id, applicant_user_id);
ALTER TABLE ONLY roomies.chat_messages ADD CONSTRAINT chat_messages_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.chat_participants ADD CONSTRAINT chat_participants_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.chat_participants ADD CONSTRAINT uq_chat_participant UNIQUE (chat_id, user_id);
ALTER TABLE ONLY roomies.chats ADD CONSTRAINT chats_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.declined_applications ADD CONSTRAINT declined_applications_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.device_tokens ADD CONSTRAINT device_tokens_pkey PRIMARY KEY (token);
ALTER TABLE ONLY roomies.device_tokens ADD CONSTRAINT device_tokens_platform_check CHECK ((platform = ANY (ARRAY['android'::text, 'ios'::text])));
ALTER TABLE ONLY roomies.emergency_contacts ADD CONSTRAINT emergency_contacts_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.events ADD CONSTRAINT events_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.exit_requests ADD CONSTRAINT exit_requests_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.house_occupants ADD CONSTRAINT house_occupants_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.house_occupants ADD CONSTRAINT uq_property_user UNIQUE (property_id, user_id);
ALTER TABLE ONLY roomies.incidents ADD CONSTRAINT incidents_amount_check CHECK ((amount >= (0)::numeric));
ALTER TABLE ONLY roomies.incidents ADD CONSTRAINT incidents_occurrences_check CHECK ((occurrences > 0));
ALTER TABLE ONLY roomies.incidents ADD CONSTRAINT incidents_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.invitations ADD CONSTRAINT invitations_agreed_deposit_check CHECK ((agreed_deposit >= (0)::numeric));
ALTER TABLE ONLY roomies.invitations ADD CONSTRAINT invitations_agreed_monthly_price_check CHECK ((agreed_monthly_price >= (0)::numeric));
ALTER TABLE ONLY roomies.invitations ADD CONSTRAINT invitations_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.listing_amenities ADD CONSTRAINT listing_amenities_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.listing_nearby_places ADD CONSTRAINT listing_nearby_places_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.listing_photos ADD CONSTRAINT listing_photos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.listing_rules ADD CONSTRAINT listing_rules_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.listing_shared_services ADD CONSTRAINT listing_shared_services_amount_check CHECK ((amount >= (0)::numeric));
ALTER TABLE ONLY roomies.listing_shared_services ADD CONSTRAINT listing_shared_services_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.listings ADD CONSTRAINT listings_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.listings ADD CONSTRAINT listings_price_check CHECK ((price >= (0)::numeric));
ALTER TABLE ONLY roomies.listings ADD CONSTRAINT listings_rooms_count_check CHECK ((rooms_count > 0));
ALTER TABLE ONLY roomies.notifications ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.price_change_proposal_responses ADD CONSTRAINT price_change_proposal_responses_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.price_change_proposal_responses ADD CONSTRAINT uq_proposal_user_response UNIQUE (proposal_id, user_id);
ALTER TABLE ONLY roomies.price_change_proposals ADD CONSTRAINT price_change_proposals_current_total_check CHECK ((current_total >= (0)::numeric));
ALTER TABLE ONLY roomies.price_change_proposals ADD CONSTRAINT price_change_proposals_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.price_change_proposals ADD CONSTRAINT price_change_proposals_proposed_total_check CHECK ((proposed_total >= (0)::numeric));
ALTER TABLE ONLY roomies.properties ADD CONSTRAINT properties_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.reviews ADD CONSTRAINT reviews_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.reviews ADD CONSTRAINT reviews_stars_check CHECK (((stars >= 1) AND (stars <= 5)));
ALTER TABLE ONLY roomies.shared_payment_shares ADD CONSTRAINT shared_payment_shares_amount_check CHECK ((amount >= (0)::numeric));
ALTER TABLE ONLY roomies.shared_payment_shares ADD CONSTRAINT shared_payment_shares_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.shared_payment_shares ADD CONSTRAINT uq_payment_user UNIQUE (shared_payment_id, user_id);
ALTER TABLE ONLY roomies.shared_payments ADD CONSTRAINT shared_payments_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.shared_payments ADD CONSTRAINT shared_payments_total_amount_check CHECK ((total_amount >= (0)::numeric));
ALTER TABLE ONLY roomies.tasks ADD CONSTRAINT tasks_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.tenant_residence_history ADD CONSTRAINT tenant_residence_history_pkey PRIMARY KEY (id);
ALTER TABLE ONLY roomies.users ADD CONSTRAINT users_email_key UNIQUE (email);
ALTER TABLE ONLY roomies.users ADD CONSTRAINT users_pkey PRIMARY KEY (id);

-- ---------- Llaves foraneas ----------

ALTER TABLE ONLY roomies.applications ADD CONSTRAINT applications_applicant_user_id_fkey FOREIGN KEY (applicant_user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.applications ADD CONSTRAINT applications_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.chat_messages ADD CONSTRAINT chat_messages_chat_id_fkey FOREIGN KEY (chat_id) REFERENCES roomies.chats(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.chat_messages ADD CONSTRAINT chat_messages_sender_user_id_fkey FOREIGN KEY (sender_user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.chat_participants ADD CONSTRAINT chat_participants_chat_id_fkey FOREIGN KEY (chat_id) REFERENCES roomies.chats(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.chat_participants ADD CONSTRAINT chat_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.chats ADD CONSTRAINT chats_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE SET NULL;
ALTER TABLE ONLY roomies.chats ADD CONSTRAINT chats_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE SET NULL;
ALTER TABLE ONLY roomies.chats ADD CONSTRAINT chats_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE ONLY roomies.declined_applications ADD CONSTRAINT declined_applications_applicant_user_id_fkey FOREIGN KEY (applicant_user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.declined_applications ADD CONSTRAINT declined_applications_application_id_fkey FOREIGN KEY (application_id) REFERENCES roomies.applications(id) ON DELETE SET NULL;
ALTER TABLE ONLY roomies.declined_applications ADD CONSTRAINT declined_applications_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.declined_applications ADD CONSTRAINT declined_applications_titular_user_id_fkey FOREIGN KEY (titular_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.device_tokens ADD CONSTRAINT device_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.emergency_contacts ADD CONSTRAINT emergency_contacts_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.events ADD CONSTRAINT events_created_by_user_id_fkey FOREIGN KEY (created_by_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.events ADD CONSTRAINT events_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.exit_requests ADD CONSTRAINT exit_requests_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.exit_requests ADD CONSTRAINT exit_requests_tenant_user_id_fkey FOREIGN KEY (tenant_user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.house_occupants ADD CONSTRAINT house_occupants_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.house_occupants ADD CONSTRAINT house_occupants_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.incidents ADD CONSTRAINT incidents_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.incidents ADD CONSTRAINT incidents_reported_by_user_id_fkey FOREIGN KEY (reported_by_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.invitations ADD CONSTRAINT invitations_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.invitations ADD CONSTRAINT invitations_recipient_user_id_fkey FOREIGN KEY (recipient_user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.invitations ADD CONSTRAINT invitations_titular_user_id_fkey FOREIGN KEY (titular_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.listing_amenities ADD CONSTRAINT listing_amenities_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.listing_nearby_places ADD CONSTRAINT listing_nearby_places_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.listing_photos ADD CONSTRAINT listing_photos_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.listing_rules ADD CONSTRAINT listing_rules_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.listing_shared_services ADD CONSTRAINT listing_shared_services_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES roomies.listings(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.listings ADD CONSTRAINT listings_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.listings ADD CONSTRAINT listings_titular_user_id_fkey FOREIGN KEY (titular_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.notifications ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.price_change_proposal_responses ADD CONSTRAINT price_change_proposal_responses_proposal_id_fkey FOREIGN KEY (proposal_id) REFERENCES roomies.price_change_proposals(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.price_change_proposal_responses ADD CONSTRAINT price_change_proposal_responses_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.price_change_proposals ADD CONSTRAINT price_change_proposals_proposed_by_user_id_fkey FOREIGN KEY (proposed_by_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.price_change_proposals ADD CONSTRAINT price_change_proposals_shared_payment_id_fkey FOREIGN KEY (shared_payment_id) REFERENCES roomies.shared_payments(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.properties ADD CONSTRAINT properties_titular_user_id_fkey FOREIGN KEY (titular_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.reviews ADD CONSTRAINT reviews_author_user_id_fkey FOREIGN KEY (author_user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.reviews ADD CONSTRAINT reviews_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.reviews ADD CONSTRAINT reviews_target_user_id_fkey FOREIGN KEY (target_user_id) REFERENCES roomies.users(id) ON DELETE SET NULL;
ALTER TABLE ONLY roomies.shared_payment_shares ADD CONSTRAINT shared_payment_shares_shared_payment_id_fkey FOREIGN KEY (shared_payment_id) REFERENCES roomies.shared_payments(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.shared_payment_shares ADD CONSTRAINT shared_payment_shares_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.shared_payments ADD CONSTRAINT shared_payments_created_by_user_id_fkey FOREIGN KEY (created_by_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.shared_payments ADD CONSTRAINT shared_payments_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.tasks ADD CONSTRAINT tasks_assigned_to_user_id_fkey FOREIGN KEY (assigned_to_user_id) REFERENCES roomies.users(id) ON DELETE RESTRICT;
ALTER TABLE ONLY roomies.tasks ADD CONSTRAINT tasks_property_id_fkey FOREIGN KEY (property_id) REFERENCES roomies.properties(id) ON DELETE CASCADE;
ALTER TABLE ONLY roomies.tenant_residence_history ADD CONSTRAINT tenant_residence_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES roomies.users(id) ON DELETE CASCADE;

-- ---------- Indices ----------

CREATE INDEX idx_chat_messages_chat_id_sent ON roomies.chat_messages USING btree (chat_id, sent_at DESC);
CREATE INDEX idx_chat_participants_user ON roomies.chat_participants USING btree (user_id);
CREATE INDEX idx_device_tokens_user ON roomies.device_tokens USING btree (user_id);
CREATE INDEX idx_events_property_date ON roomies.events USING btree (property_id, event_date);
CREATE INDEX idx_house_occupants_property_status ON roomies.house_occupants USING btree (property_id, status);
CREATE INDEX idx_house_occupants_user_id ON roomies.house_occupants USING btree (user_id);
CREATE INDEX idx_incidents_property_status ON roomies.incidents USING btree (property_id, status);
CREATE INDEX idx_listings_price ON roomies.listings USING btree (price);
CREATE INDEX idx_listings_property_id ON roomies.listings USING btree (property_id);
CREATE INDEX idx_listings_status ON roomies.listings USING btree (status);
CREATE INDEX idx_notifications_user_read ON roomies.notifications USING btree (user_id, is_read, created_at DESC);
CREATE INDEX idx_properties_country ON roomies.properties USING btree (country_code);
CREATE INDEX idx_properties_zone ON roomies.properties USING btree (zone);
CREATE INDEX idx_reviews_property ON roomies.reviews USING btree (property_id);
CREATE INDEX idx_reviews_target_user ON roomies.reviews USING btree (target_user_id);
CREATE INDEX idx_shared_payment_shares_payment ON roomies.shared_payment_shares USING btree (shared_payment_id);
CREATE INDEX idx_shared_payment_shares_user ON roomies.shared_payment_shares USING btree (user_id);
CREATE INDEX idx_tasks_property_done ON roomies.tasks USING btree (property_id, done);
CREATE INDEX idx_users_email ON roomies.users USING btree (email);
CREATE INDEX idx_users_role ON roomies.users USING btree (role);

-- ---------- Vistas ----------

CREATE VIEW roomies.listings_with_properties WITH (security_invoker=true) AS
 SELECT l.id,
    l.property_id,
    p.name,
    p.exact_address,
    p.zone,
    p.city,
    p.state,
    l.price,
    l.currency,
    l.size_description AS description,
    l.rooms_count,
    l.status,
    l.cover_photo_url,
    p.country_code,
    p.latitude,
    p.longitude,
    u.id AS userid,
    u.nickname
   FROM roomies.properties p,
    roomies.listings l,
    roomies.users u
  WHERE ((p.id = l.property_id) AND (u.id = p.titular_user_id));

-- ---------- Triggers ----------

CREATE TRIGGER trg_notify_event AFTER INSERT ON roomies.chat_messages FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_chats_updated_at BEFORE UPDATE ON roomies.chats FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_notify_event AFTER INSERT ON roomies.declined_applications FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_emergency_contacts_updated_at BEFORE UPDATE ON roomies.emergency_contacts FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_notify_event AFTER INSERT ON roomies.events FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_exit_requests_updated_at BEFORE UPDATE ON roomies.exit_requests FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_notify_event AFTER INSERT OR UPDATE OF status ON roomies.exit_requests FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_house_occupants_updated_at BEFORE UPDATE ON roomies.house_occupants FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_incidents_updated_at BEFORE UPDATE ON roomies.incidents FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_notify_event AFTER INSERT ON roomies.incidents FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_notify_event AFTER INSERT OR UPDATE OF status ON roomies.invitations FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_listings_updated_at BEFORE UPDATE ON roomies.listings FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_notifications_push AFTER INSERT ON roomies.notifications REFERENCING NEW TABLE AS inserted FOR EACH STATEMENT EXECUTE FUNCTION roomies.dispatch_push();
CREATE TRIGGER trg_notify_event AFTER INSERT ON roomies.price_change_proposals FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_properties_updated_at BEFORE UPDATE ON roomies.properties FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_notify_event AFTER INSERT OR UPDATE OF tenant_confirmed, titular_confirmed ON roomies.shared_payment_shares FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_shared_payment_shares_updated_at BEFORE UPDATE ON roomies.shared_payment_shares FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_sync_payment_share_status BEFORE INSERT OR UPDATE OF tenant_confirmed, titular_confirmed ON roomies.shared_payment_shares FOR EACH ROW EXECUTE FUNCTION roomies.sync_payment_share_status();
CREATE TRIGGER trg_shared_payments_updated_at BEFORE UPDATE ON roomies.shared_payments FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();
CREATE TRIGGER trg_notify_event AFTER INSERT OR UPDATE OF assigned_to_user_id ON roomies.tasks FOR EACH ROW EXECUTE FUNCTION roomies.notify_event();
CREATE TRIGGER trg_users_updated_at BEFORE UPDATE ON roomies.users FOR EACH ROW EXECUTE FUNCTION roomies.set_updated_at();

-- ---------- Row Level Security ----------

ALTER TABLE roomies.applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.chat_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.declined_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.emergency_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.exit_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.house_occupants ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.invitations ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.listing_amenities ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.listing_nearby_places ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.listing_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.listing_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.listing_shared_services ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.price_change_proposal_responses ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.price_change_proposals ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.properties ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.shared_payment_shares ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.shared_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.tenant_residence_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE roomies.users ENABLE ROW LEVEL SECURITY;

-- ---------- Politicas ----------

CREATE POLICY "Participants read messages" ON roomies.chat_messages AS PERMISSIVE FOR SELECT TO authenticated USING (roomies.is_chat_participant(chat_id));
CREATE POLICY "Participants send as themselves" ON roomies.chat_messages AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((sender_user_id = ( SELECT auth.uid() AS uid)) AND roomies.is_chat_participant(chat_id) AND ((length(btrim(text)) >= 1) AND (length(btrim(text)) <= 2000))));
CREATE POLICY "Participants read participants" ON roomies.chat_participants AS PERMISSIVE FOR SELECT TO authenticated USING (roomies.is_chat_participant(chat_id));
CREATE POLICY "Participants read chats" ON roomies.chats AS PERMISSIVE FOR SELECT TO authenticated USING (roomies.is_chat_participant(id));
CREATE POLICY "Enable Select for authenticated users only" ON roomies.emergency_contacts AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Enable insert for authenticated users only" ON roomies.emergency_contacts AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Policy with table joins" ON roomies.emergency_contacts AS PERMISSIVE FOR UPDATE TO PUBLIC USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));
CREATE POLICY "Enable delete for users based on user_id" ON roomies.events AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.uid() = id));
CREATE POLICY "Enable insert for authenticated users only" ON roomies.events AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.events AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Policy with table joins" ON roomies.events AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = id));
CREATE POLICY "Enable insert for authenticated users only" ON roomies.exit_requests AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.exit_requests AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Enable insert for authenticated users only" ON roomies.house_occupants AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.house_occupants AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Occupant or titular can read occupants" ON roomies.house_occupants AS PERMISSIVE FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM roomies.properties p
  WHERE ((p.id = house_occupants.property_id) AND (p.titular_user_id = ( SELECT auth.uid() AS uid)))))));
CREATE POLICY "Policy with table joins" ON roomies.house_occupants AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = id));
CREATE POLICY "Titular can add self as occupant" ON roomies.house_occupants AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (role = 'LEASEHOLDER'::roomies.occupant_role) AND (EXISTS ( SELECT 1
   FROM roomies.properties p
  WHERE ((p.id = house_occupants.property_id) AND (p.titular_user_id = ( SELECT auth.uid() AS uid)))))));
CREATE POLICY "Titular lee incidents" ON roomies.incidents AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM roomies.properties p
  WHERE ((p.id = incidents.property_id) AND (p.titular_user_id = auth.uid())))));
CREATE POLICY "Titular lee invitations" ON roomies.invitations AS PERMISSIVE FOR SELECT TO authenticated USING ((titular_user_id = auth.uid()));
CREATE POLICY "Enable insert for authenticated users only" ON roomies.listing_amenities AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.listing_amenities AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Enable insert for authenticated users only" ON roomies.listing_nearby_places AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.listing_nearby_places AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Enable insert for authenticated users only" ON roomies.listing_rules AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.listing_rules AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Enable insert for authenticated users only" ON roomies.listing_shared_services AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.listing_shared_services AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Enable insert for authenticated users only" ON roomies.listings AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.listings AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Enable read access for all Authenticated" ON roomies.notifications AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Update notifications" ON roomies.notifications AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));
CREATE POLICY notifications_delete_own ON roomies.notifications AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.uid() = user_id));
CREATE POLICY notifications_select_own ON roomies.notifications AS PERMISSIVE FOR SELECT TO authenticated USING ((auth.uid() = user_id));
CREATE POLICY notifications_update_own ON roomies.notifications AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));
CREATE POLICY "Enable insert for authenticated users only" ON roomies.properties AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.properties AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Enable insert for authenticated users only" ON roomies.reviews AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.reviews AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Titular lee shared_payments" ON roomies.shared_payments AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM roomies.properties p
  WHERE ((p.id = shared_payments.property_id) AND (p.titular_user_id = auth.uid())))));
CREATE POLICY "Enable delete for users based on user_id" ON roomies.tasks AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.uid() = id));
CREATE POLICY "Enable insert for authenticated users only" ON roomies.tasks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Enable read access for all users" ON roomies.tasks AS PERMISSIVE FOR SELECT TO PUBLIC USING (true);
CREATE POLICY "Policy with table joins" ON roomies.tasks AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = id));
CREATE POLICY "Enable read access for all users" ON roomies.users AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Policy with table joins" ON roomies.users AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = id)) WITH CHECK ((auth.uid() = id));

-- ---------- Permisos ----------

GRANT USAGE ON SCHEMA roomies TO anon;
GRANT USAGE ON SCHEMA roomies TO authenticated;
GRANT USAGE ON SCHEMA roomies TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.applications TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.applications TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.applications TO service_role;
GRANT SELECT ON TABLE roomies.chat_messages TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.chat_messages TO service_role;
GRANT SELECT ON TABLE roomies.chat_participants TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.chat_participants TO service_role;
GRANT SELECT ON TABLE roomies.chats TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.chats TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.declined_applications TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.declined_applications TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.declined_applications TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.device_tokens TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.emergency_contacts TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.emergency_contacts TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.emergency_contacts TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.events TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.events TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.events TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.exit_requests TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.exit_requests TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.exit_requests TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.house_occupants TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.house_occupants TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.house_occupants TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.incidents TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.incidents TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.incidents TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.invitations TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.invitations TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.invitations TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_amenities TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_amenities TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_amenities TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_nearby_places TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_nearby_places TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_nearby_places TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_photos TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_photos TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_photos TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_rules TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_rules TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_rules TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_shared_services TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_shared_services TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listing_shared_services TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listings TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listings TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listings TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listings_with_properties TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listings_with_properties TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.listings_with_properties TO service_role;
GRANT DELETE, SELECT ON TABLE roomies.notifications TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.notifications TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.price_change_proposal_responses TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.price_change_proposal_responses TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.price_change_proposal_responses TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.price_change_proposals TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.price_change_proposals TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.price_change_proposals TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.properties TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.properties TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.properties TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.reviews TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.reviews TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.reviews TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.shared_payment_shares TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.shared_payment_shares TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.shared_payment_shares TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.shared_payments TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.shared_payments TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.shared_payments TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.tasks TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.tasks TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.tasks TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.tenant_residence_history TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.tenant_residence_history TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.tenant_residence_history TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.users TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.users TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE roomies.users TO service_role;

-- ---------- Comentarios ----------

COMMENT ON COLUMN roomies.properties.address2 IS 'Address line 2';

-- ---------- REFERENCIA (no se ejecuta): version y extensiones ----------

-- PostgreSQL 17.6
-- extension pg_net en esquema extensions
-- extension pg_stat_statements en esquema extensions
-- extension pgcrypto en esquema extensions
-- extension plpgsql en esquema pg_catalog
-- extension supabase_vault en esquema vault
-- extension uuid-ossp en esquema extensions

-- ---------- REFERENCIA: columnas de auth ----------

-- auth.identities (
--     provider_id text NOT NULL,
--     user_id uuid NOT NULL,
--     identity_data jsonb NOT NULL,
--     provider text NOT NULL,
--     last_sign_in_at timestamp with time zone,
--     created_at timestamp with time zone,
--     updated_at timestamp with time zone,
--     email text GENERATED ALWAYS AS (lower((identity_data ->> 'email'::text))) STORED,
--     id uuid DEFAULT gen_random_uuid() NOT NULL
-- )
-- auth.users (
--     instance_id uuid,
--     id uuid NOT NULL,
--     aud character varying(255),
--     role character varying(255),
--     email character varying(255),
--     encrypted_password character varying(255),
--     email_confirmed_at timestamp with time zone,
--     invited_at timestamp with time zone,
--     confirmation_token character varying(255),
--     confirmation_sent_at timestamp with time zone,
--     recovery_token character varying(255),
--     recovery_sent_at timestamp with time zone,
--     email_change_token_new character varying(255),
--     email_change character varying(255),
--     email_change_sent_at timestamp with time zone,
--     last_sign_in_at timestamp with time zone,
--     raw_app_meta_data jsonb,
--     raw_user_meta_data jsonb,
--     is_super_admin boolean,
--     created_at timestamp with time zone,
--     updated_at timestamp with time zone,
--     phone text DEFAULT NULL::character varying,
--     phone_confirmed_at timestamp with time zone,
--     phone_change text DEFAULT ''::character varying,
--     phone_change_token character varying(255) DEFAULT ''::character varying,
--     phone_change_sent_at timestamp with time zone,
--     confirmed_at timestamp with time zone GENERATED ALWAYS AS (LEAST(email_confirmed_at, phone_confirmed_at)) STORED,
--     email_change_token_current character varying(255) DEFAULT ''::character varying,
--     email_change_confirm_status smallint DEFAULT 0,
--     banned_until timestamp with time zone,
--     reauthentication_token character varying(255) DEFAULT ''::character varying,
--     reauthentication_sent_at timestamp with time zone,
--     is_sso_user boolean DEFAULT false NOT NULL,
--     deleted_at timestamp with time zone,
--     is_anonymous boolean DEFAULT false NOT NULL
-- )

-- ---------- REFERENCIA: restricciones e indices unicos de auth ----------

-- CREATE UNIQUE INDEX identities_pkey ON auth.identities USING btree (id)
-- CREATE UNIQUE INDEX identities_provider_id_provider_unique ON auth.identities USING btree (provider_id, provider)
-- auth.identities: identities_pkey PRIMARY KEY (id)
-- auth.identities: identities_provider_id_provider_unique UNIQUE (provider_id, provider)
-- auth.identities: identities_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
-- CREATE UNIQUE INDEX users_pkey ON auth.users USING btree (id)
-- CREATE UNIQUE INDEX confirmation_token_idx ON auth.users USING btree (confirmation_token) WHERE ((confirmation_token)::text !~ '^[0-9 ]*$'::text)
-- CREATE UNIQUE INDEX recovery_token_idx ON auth.users USING btree (recovery_token) WHERE ((recovery_token)::text !~ '^[0-9 ]*$'::text)
-- CREATE UNIQUE INDEX email_change_token_current_idx ON auth.users USING btree (email_change_token_current) WHERE ((email_change_token_current)::text !~ '^[0-9 ]*$'::text)
-- CREATE UNIQUE INDEX email_change_token_new_idx ON auth.users USING btree (email_change_token_new) WHERE ((email_change_token_new)::text !~ '^[0-9 ]*$'::text)
-- CREATE UNIQUE INDEX reauthentication_token_idx ON auth.users USING btree (reauthentication_token) WHERE ((reauthentication_token)::text !~ '^[0-9 ]*$'::text)
-- CREATE UNIQUE INDEX users_email_partial_key ON auth.users USING btree (email) WHERE (is_sso_user = false)
-- CREATE UNIQUE INDEX users_phone_key ON auth.users USING btree (phone)
-- auth.users: users_email_change_confirm_status_check CHECK (((email_change_confirm_status >= 0) AND (email_change_confirm_status <= 2)))
-- auth.users: users_phone_key UNIQUE (phone)
-- auth.users: users_pkey PRIMARY KEY (id)

-- ---------- REFERENCIA: triggers de auth ----------

-- CREATE TRIGGER on_roomies_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION roomies.handle_new_roomies_user(); estado=O
