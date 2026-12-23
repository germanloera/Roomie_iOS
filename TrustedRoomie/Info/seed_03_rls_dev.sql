-- ============================================================================
-- seed_03_rls_dev.sql  ·  OPCIONAL. Revisar antes de usar en produccion.
-- Agrega permisos de LECTURA solo donde hoy faltan. No quita ni cambia tus
-- politicas, y no permite escribir. Para quitarlo, borra las "dev_read_*".
--   · Sin lectura para nadie: applications, declined_applications, listing_photos,
--     shared_payment_shares, price_change_proposals (y sus respuestas) y
--     tenant_residence_history.
--   · Solo las leia el titular: incidents, invitations, shared_payments.
-- device_tokens se queda sin lectura a proposito.
-- ============================================================================
DO $seed$
DECLARE
    p record;
BEGIN
    FOR p IN SELECT * FROM (VALUES
        ('listing_photos', 'anon, authenticated', 'true'),
        ('tenant_residence_history', 'authenticated', 'true'),
        ('applications', 'authenticated',
            'applicant_user_id = (SELECT auth.uid()) OR EXISTS (SELECT 1 FROM roomies.listings l WHERE l.id = applications.listing_id AND l.titular_user_id = (SELECT auth.uid()))'),
        ('declined_applications', 'authenticated', '(SELECT auth.uid()) IN (applicant_user_id, titular_user_id)'),
        ('invitations', 'authenticated', 'recipient_user_id = (SELECT auth.uid())'),
        ('incidents', 'authenticated',
            'EXISTS (SELECT 1 FROM roomies.house_occupants o WHERE o.property_id = incidents.property_id AND o.user_id = (SELECT auth.uid()) AND o.status <> ''finalizado'')'),
        ('shared_payments', 'authenticated',
            'EXISTS (SELECT 1 FROM roomies.house_occupants o WHERE o.property_id = shared_payments.property_id AND o.user_id = (SELECT auth.uid()) AND o.status <> ''finalizado'')'),
        -- Estas heredan el permiso del pago: si ves el pago, ves sus partes y propuestas.
        ('shared_payment_shares', 'authenticated',
            'EXISTS (SELECT 1 FROM roomies.shared_payments s WHERE s.id = shared_payment_shares.shared_payment_id)'),
        ('price_change_proposals', 'authenticated',
            'EXISTS (SELECT 1 FROM roomies.shared_payments s WHERE s.id = price_change_proposals.shared_payment_id)'),
        ('price_change_proposal_responses', 'authenticated',
            'EXISTS (SELECT 1 FROM roomies.price_change_proposals c WHERE c.id = price_change_proposal_responses.proposal_id)')
    ) AS v(tbl, roles, cond) LOOP
        EXECUTE format('GRANT SELECT ON roomies.%I TO %s', p.tbl, p.roles);
        EXECUTE format('DROP POLICY IF EXISTS %I ON roomies.%I', 'dev_read_' || p.tbl, p.tbl);
        EXECUTE format('CREATE POLICY %I ON roomies.%I FOR SELECT TO %s USING (%s)', 'dev_read_' || p.tbl, p.tbl, p.roles, p.cond);
    END LOOP;
END $seed$;
