-- ============================================================================
-- fix_guest_listings_view.sql
-- REEMPLAZADO por fix_exposed_address.sql. No lo ejecutes despues de aquel:
-- devolveria la vista anterior y los usuarios sin sesion no verian anuncios.
--
-- Permite que los usuarios sin sesion (anon) vean los anuncios en Explorar.
--
-- La vista unia roomies.users con INNER JOIN. Como anon no puede leer users,
-- recibia 0 filas. Con LEFT JOIN recibe los anuncios con userid y nickname nulos.
-- No cambia permisos ni politicas: users sigue cerrada para anon.
-- Se puede ejecutar mas de una vez.
-- ============================================================================
CREATE OR REPLACE VIEW roomies.listings_with_properties WITH (security_invoker=true) AS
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
   FROM roomies.listings l
     JOIN roomies.properties p ON p.id = l.property_id
     LEFT JOIN roomies.users u ON u.id = p.titular_user_id;
