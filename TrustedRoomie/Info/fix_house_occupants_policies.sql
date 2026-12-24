-- ============================================================================
-- fix_house_occupants_policies.sql
-- Impide que un usuario se agregue como ocupante de una propiedad ajena.
--
--   · "Enable insert for authenticated users only" dejaba insertar cualquier fila.
--   · "Policy with table joins" (UPDATE) comparaba auth.uid() con el id de la fila,
--     no con user_id. Ninguna fila normal la cumple, pero permitia crear una con
--     ese id y despues moverla a otra propiedad.
--
-- Sigue funcionando el alta del titular al publicar, la unica que hacen las apps
-- de iOS y Android. Cuando exista "aceptar invitacion", el alta del inquilino debe
-- hacerse con una funcion SECURITY DEFINER que compruebe la invitacion.
-- Se puede ejecutar mas de una vez.
-- ============================================================================
BEGIN;

DROP POLICY IF EXISTS "Enable insert for authenticated users only" ON roomies.house_occupants;
DROP POLICY IF EXISTS "Policy with table joins" ON roomies.house_occupants;

DROP POLICY IF EXISTS "Titular can add self as occupant" ON roomies.house_occupants;
CREATE POLICY "Titular can add self as occupant" ON roomies.house_occupants
    AS PERMISSIVE FOR INSERT TO authenticated
    WITH CHECK (
        user_id = (SELECT auth.uid())
        AND role = 'LEASEHOLDER'::roomies.occupant_role
        AND EXISTS (SELECT 1 FROM roomies.properties p
                    WHERE p.id = house_occupants.property_id
                      AND p.titular_user_id = (SELECT auth.uid()))
    );

COMMIT;
