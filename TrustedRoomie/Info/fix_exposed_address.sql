-- ============================================================================
-- fix_exposed_address.sql  ·  OPCIONAL
-- Lo que muestra la app lo decide el flag "show_exact_address" de Flagsmith.
-- Ese flag no cambia lo que envia la API: este script agrega un candado en el
-- servidor, para cuando la direccion deba ser realmente privada.
--
--   CERRAR:  UPDATE roomies.app_settings SET enabled = false WHERE key = 'show_exact_address';
--   ABRIR:   UPDATE roomies.app_settings SET enabled = true  WHERE key = 'show_exact_address';
--
-- Empieza ABIERTO: la direccion se envia y decide Flagsmith. Cerrado, la API no
-- envia la direccion y redondea el pin a unos 100 m, porque el punto exacto
-- tambien la revela. El titular y los ocupantes siempre reciben los datos exactos.
--
-- La tabla properties queda cerrada para los demas en ambos casos: los anuncios
-- se leen por la vista listings_with_properties.
--
-- Reemplaza a fix_guest_listings_view.sql: no ejecutes aquel despues de este.
-- Se puede ejecutar mas de una vez y conserva el estado del candado.
-- ============================================================================
BEGIN;

-- ---------- Candado ----------
CREATE TABLE IF NOT EXISTS roomies.app_settings (
    key text PRIMARY KEY,
    enabled boolean NOT NULL DEFAULT false,
    description text
);
-- Sin politicas ni permisos: solo se cambia desde el panel de Supabase.
ALTER TABLE roomies.app_settings ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON roomies.app_settings FROM PUBLIC, anon, authenticated;

INSERT INTO roomies.app_settings (key, enabled, description)
VALUES ('show_exact_address', true, 'Envia a todos la direccion y el punto exactos de los anuncios')
ON CONFLICT (key) DO NOTHING;

-- ---------- Quien ve los datos exactos ----------
CREATE OR REPLACE FUNCTION roomies.is_property_member(p_property_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT EXISTS (SELECT 1 FROM roomies.properties
                   WHERE id = p_property_id AND titular_user_id = (SELECT auth.uid()))
        OR EXISTS (SELECT 1 FROM roomies.house_occupants
                   WHERE property_id = p_property_id AND user_id = (SELECT auth.uid())
                     AND status::text <> 'finalizado');
$function$;

CREATE OR REPLACE FUNCTION roomies.can_see_exact_address(p_property_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT coalesce((SELECT enabled FROM roomies.app_settings WHERE key = 'show_exact_address'), false)
        OR roomies.is_property_member(p_property_id);
$function$;

GRANT EXECUTE ON FUNCTION roomies.is_property_member(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION roomies.can_see_exact_address(uuid) TO anon, authenticated;

-- ---------- Vista de anuncios ----------
-- Usa los permisos de su dueno (security_invoker=false) porque properties queda
-- cerrada. Por eso cada dato privado se filtra aqui: direccion, punto y titular.
CREATE OR REPLACE VIEW roomies.listings_with_properties WITH (security_invoker=false) AS
 SELECT l.id,
    l.property_id,
    p.name,
    (CASE WHEN a.exact THEN p.exact_address END)::character varying(255) AS exact_address,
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
    (CASE WHEN a.exact THEN p.latitude ELSE round(p.latitude, 3) END)::numeric(10,7) AS latitude,
    (CASE WHEN a.exact THEN p.longitude ELSE round(p.longitude, 3) END)::numeric(10,7) AS longitude,
    u.id AS userid,
    u.nickname
   FROM roomies.listings l
     JOIN roomies.properties p ON p.id = l.property_id
     CROSS JOIN LATERAL (SELECT roomies.can_see_exact_address(p.id) AS exact) a
     LEFT JOIN roomies.users u ON u.id = p.titular_user_id AND (SELECT auth.uid()) IS NOT NULL;

REVOKE ALL ON roomies.listings_with_properties FROM PUBLIC, anon, authenticated;
GRANT SELECT ON roomies.listings_with_properties TO anon, authenticated;

-- ---------- Tabla properties ----------
DROP POLICY IF EXISTS "Enable read access for all users" ON roomies.properties;
DROP POLICY IF EXISTS "Members read their property" ON roomies.properties;
-- La primera condicion permite leer la fila recien insertada al publicar.
CREATE POLICY "Members read their property" ON roomies.properties
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (titular_user_id = (SELECT auth.uid()) OR roomies.is_property_member(id));

COMMIT;
