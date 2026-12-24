-- ============================================================================
-- fix_guest_listing_photos.sql
-- Permite leer las fotos de los anuncios, tambien a usuarios sin sesion (anon).
--
-- listing_photos tiene RLS activo y ninguna politica de lectura, asi que nadie
-- recibe filas. No hace falta si ya ejecutaste seed_03_rls_dev.sql.
-- Solo agrega lectura: no permite escribir. Se puede ejecutar mas de una vez.
-- ============================================================================
GRANT SELECT ON roomies.listing_photos TO anon, authenticated;
DROP POLICY IF EXISTS "Enable read access for all users" ON roomies.listing_photos;
CREATE POLICY "Enable read access for all users" ON roomies.listing_photos
    AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
