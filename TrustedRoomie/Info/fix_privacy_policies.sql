-- ============================================================================
-- fix_privacy_policies.sql
-- Cierra datos personales que cualquier usuario con sesion podia leer o cambiar.
--
--   · emergency_contacts: se podian leer e insertar contactos de otras personas.
--   · notifications: se podian leer los avisos de otras personas.
--   · users: se podian leer el correo y el telefono de todos, y cada quien podia
--     cambiar su propio role y verified.
--
-- Cada usuario sigue leyendo y editando su fila completa de users. De los demas
-- solo se ve lo que publica la vista user_profiles: id, name, nickname y verified.
--
-- ORDEN: una app que aun embebe "users!..." recibe null en lugar del nombre de otra
-- persona, y Android no puede leer asi la lista de tareas (Task.users no admite
-- null). Una app que ya usa user_profiles necesita que la vista exista. Para no
-- cortar a nadie, ejecuta este archivo dos veces:
--   1. Con la linea marcada "CIERRE" comentada, antes de publicar las apps.
--   2. Completo, cuando iOS y Android ya usen user_profiles. Hasta entonces el correo
--      y el telefono siguen expuestos.
--
-- No ejecutes fix_guest_listings_view.sql despues de este: la vista volveria a leer
-- users y faltarian el titular y su apodo. fix_exposed_address.sql si es compatible.
-- Se puede ejecutar mas de una vez.
-- ============================================================================
BEGIN;

-- ---------- emergency_contacts ----------
-- La politica de UPDATE ya exige ser el dueno.
DROP POLICY IF EXISTS "Enable Select for authenticated users only" ON roomies.emergency_contacts;
DROP POLICY IF EXISTS "Enable insert for authenticated users only" ON roomies.emergency_contacts;

DROP POLICY IF EXISTS "Owner reads emergency contacts" ON roomies.emergency_contacts;
CREATE POLICY "Owner reads emergency contacts" ON roomies.emergency_contacts
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (user_id = (SELECT auth.uid()));

-- Las apps guardan con upsert, que tambien pasa por la politica de INSERT.
DROP POLICY IF EXISTS "Owner adds emergency contacts" ON roomies.emergency_contacts;
CREATE POLICY "Owner adds emergency contacts" ON roomies.emergency_contacts
    AS PERMISSIVE FOR INSERT TO authenticated
    WITH CHECK (user_id = (SELECT auth.uid()));

-- ---------- notifications ----------
DROP POLICY IF EXISTS "Enable read access for all Authenticated" ON roomies.notifications;

DROP POLICY IF EXISTS notifications_select_own ON roomies.notifications;
CREATE POLICY notifications_select_own ON roomies.notifications
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (user_id = (SELECT auth.uid()));

-- ---------- users: datos publicos ----------
-- Usa los permisos de su dueno (security_invoker=false) para mostrar a los demas
-- usuarios; por eso solo puede incluir columnas publicas. Sin sesion no da filas.
CREATE OR REPLACE VIEW roomies.user_profiles WITH (security_invoker=false) AS
 SELECT id, name, nickname, verified
   FROM roomies.users
  WHERE (SELECT auth.uid()) IS NOT NULL;

-- Solo lectura: escribir en la vista se saltaria las politicas de users.
-- anon la necesita porque listings_with_properties la consulta con sus permisos.
REVOKE ALL ON roomies.user_profiles FROM PUBLIC, anon, authenticated;
GRANT SELECT ON roomies.user_profiles TO anon, authenticated;

-- Si la vista de anuncios lee users con los permisos de quien consulta, perderia los
-- anuncios ajenos (o su titular). Se conserva igual, pero leyendo user_profiles.
DO $$
DECLARE
    v_definition text;
BEGIN
    PERFORM set_config('search_path', '', true); -- pg_get_viewdef escribe asi el esquema
    SELECT pg_get_viewdef(c.oid) INTO v_definition
    FROM pg_class c
    WHERE c.oid = 'roomies.listings_with_properties'::regclass
      AND EXISTS (SELECT 1 FROM pg_options_to_table(c.reloptions)
                  WHERE option_name = 'security_invoker' AND option_value::boolean);

    IF v_definition LIKE '%roomies.users%' THEN
        EXECUTE 'CREATE OR REPLACE VIEW roomies.listings_with_properties WITH (security_invoker=true) AS '
            || replace(v_definition, 'roomies.users', 'roomies.user_profiles');
    END IF;
END $$;

-- ---------- users: lectura ----------
DROP POLICY IF EXISTS "User reads own row" ON roomies.users;
CREATE POLICY "User reads own row" ON roomies.users
    AS PERMISSIVE FOR SELECT TO authenticated
    USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "Enable read access for all users" ON roomies.users; -- CIERRE

-- ---------- users: role y verified ----------
-- Las apps cambian su rol a LEASEHOLDER justo despues de publicar; se permite solo si
-- el usuario ya es titular de una propiedad. Los demas cambios los hace el servidor.
-- Es SECURITY INVOKER a proposito: dentro de una funcion SECURITY DEFINER, como
-- respond_invitation, current_user es el dueno de la funcion y no se restringe.
CREATE OR REPLACE FUNCTION roomies.protect_user_columns()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
    IF current_user NOT IN ('anon', 'authenticated') THEN
        RETURN NEW;
    END IF;

    IF NEW.verified IS DISTINCT FROM OLD.verified THEN
        RAISE EXCEPTION 'verified_not_allowed' USING ERRCODE = '42501';
    END IF;

    IF NEW.role IS DISTINCT FROM OLD.role
       AND NOT (NEW.role = 'LEASEHOLDER'::roomies.user_role
                AND EXISTS (SELECT 1 FROM roomies.properties WHERE titular_user_id = OLD.id)) THEN
        RAISE EXCEPTION 'role_not_allowed' USING ERRCODE = '42501';
    END IF;

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE TRIGGER trg_users_protect_columns BEFORE UPDATE ON roomies.users
    FOR EACH ROW EXECUTE FUNCTION roomies.protect_user_columns();

-- La API debe conocer la vista para poder embeberla.
NOTIFY pgrst, 'reload schema';

COMMIT;

-- Revisa el resultado: ninguna politica de SELECT o INSERT debe decir "true".
SELECT tablename, policyname, cmd, roles, qual, with_check
FROM pg_policies
WHERE schemaname = 'roomies' AND tablename IN ('emergency_contacts', 'notifications', 'users')
ORDER BY tablename, cmd, policyname;
