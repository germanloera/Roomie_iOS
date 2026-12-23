-- ============================================================================
-- seed_02_data.sql  ·  SOLO DATOS DE PRUEBA
-- Llena las tablas de convivencia, pagos, chats, solicitudes, etc.
-- Requiere seed_01_tenants.sql. No modifica usuarios, propiedades ni listings.
-- Se puede correr mas de una vez: los IDs son fijos y no se duplican filas.
-- Las fechas son relativas al dia en que se corre por primera vez.
-- ============================================================================
-- Todo va en UN solo bloque DO: se aplica completo o no se aplica nada, y no
-- depende de que el editor conserve tablas temporales entre sentencias.
-- (Las tablas temporales se crean con EXECUTE para que el editor no intente
-- activarles RLS al final, cuando ya no existen.)
--
-- Mientras corre, pausa los triggers trg_notify_event y trg_notifications_push
-- para no mandar push ni duplicar avisos; al terminar los deja como estaban.
DO $seed$
DECLARE
    missing text;
    paused text[];
    tg text;
BEGIN

-- UUID fijo a partir de una clave legible.
CREATE OR REPLACE FUNCTION pg_temp.sid(k text) RETURNS uuid LANGUAGE sql IMMUTABLE AS
$$ SELECT extensions.uuid_generate_v5(extensions.uuid_ns_url(), 'roomies-seed:' || k) $$;

-- ---------------------------------------------------------------- Asignaciones
-- Casa n: leaseholder, tenant 1, tenant 2
EXECUTE 'CREATE TEMP ' || 'TABLE seed_map (n int, lh_email text, t1_email text, t2_email text) ON COMMIT DROP';
INSERT INTO seed_map VALUES
    (1,'adriana@test.com','abril.acosta@test.com','agustin.caamal@test.com'),
    (2,'alejandro@test.com','aitana.cocom@test.com','alan.esquivel@test.com'),
    (3,'beatriz@test.com','alberto.garza@test.com','alma.lara@test.com'),
    (4,'bruno@test.com','alondra.avila@test.com','amelia.canul@test.com'),
    (5,'camila@test.com','angel.cordova@test.com','antonio.figueroa@test.com'),
    (6,'cesar@test.com','araceli.gongora@test.com','armando.macias@test.com'),
    (7,'daniela@test.com','arturo.benitez@test.com','aurora.carrillo@test.com'),
    (8,'eduardo@test.com','axel.correa@test.com','barbara.galindo@test.com'),
    (9,'esther@test.com','benito.herrera@test.com','bernardo.mendoza@test.com'),
    (10,'fabian@test.com','berta.burgos@test.com','blanca.chavez@test.com'),
    (11,'fernanda@test.com','brenda.dzul@test.com','carla.gamboa@test.com'),
    (12,'gabriel@test.com','carolina.izquierdo@test.com','catalina.arias@test.com'),
    (13,'gloria@test.com','cecilia.calderon@test.com','clara.colli@test.com'),
    (14,'gustavo@test.com','claudia.estrada@test.com','cristian.gil@test.com'),
    (15,'hector@test.com','damian.lugo@test.com','dario.balam@test.com'),
    (16,'ingrid@test.com','david.cardenas@test.com','denisse.coronado@test.com'),
    (17,'isabel@test.com','dolores.franco@test.com','dulce.guzman@test.com'),
    (18,'ivan@test.com','edgar.marquez@test.com','efrain.bravo@test.com'),
    (19,'jimena@test.com','elias.casas@test.com','emilia.cuevas@test.com'),
    (20,'joaquin@test.com','emilio.gallardo@test.com','enrique.huerta@test.com'),
    (21,'julia@test.com','ernesto.arias@test.com','esteban.calderon@test.com'),
    (22,'karen@test.com','eva.colli@test.com','ezequiel.estrada@test.com'),
    (23,'leonardo@test.com','fatima.gil@test.com','federico.lugo@test.com'),
    (24,'leticia@test.com','felipe.balam@test.com','fernando.cardenas@test.com'),
    (25,'lorenzo@test.com','flor.coronado@test.com','francisco.franco@test.com'),
    (26,'manuel@test.com','gael.guzman@test.com','genaro.marquez@test.com'),
    (27,'marcela@test.com','gerardo.bravo@test.com','gilberto.casas@test.com'),
    (28,'mariana@test.com','graciela.cuevas@test.com','guadalupe.gallardo@test.com'),
    (29,'mauricio@test.com','hugo.huerta@test.com','humberto.acosta@test.com'),
    (30,'mercedes@test.com','ignacio.caamal@test.com','irene.cocom@test.com'),
    (31,'monica@test.com','iris.esquivel@test.com','ismael.garza@test.com'),
    (32,'natalia@test.com','itzel.lara@test.com','javier.avila@test.com'),
    (33,'nicolas@test.com','jazmin.canul@test.com','jesus.cordova@test.com'),
    (34,'norma@test.com','jose.figueroa@test.com','juan.gongora@test.com'),
    (35,'octavio@test.com','judith.macias@test.com','julian.benitez@test.com'),
    (36,'olivia@test.com','karla.carrillo@test.com','laura.correa@test.com'),
    (37,'patricia@test.com','leandro.galindo@test.com','liliana.herrera@test.com'),
    (38,'rafael@test.com','lorena.mendoza@test.com','luciana.burgos@test.com'),
    (39,'raquel@test.com','magdalena.chavez@test.com','marco.dzul@test.com'),
    (40,'ricardo@test.com','marina.gamboa@test.com','mario.izquierdo@test.com'),
    (41,'rocio@test.com','martha.avila@test.com','martin.canul@test.com'),
    (42,'rodrigo@test.com','mateo.cordova@test.com','melissa.figueroa@test.com'),
    (43,'rosario@test.com','mireya.gongora@test.com','nadia.macias@test.com'),
    (44,'samuel@test.com','noemi.benitez@test.com','omar.carrillo@test.com'),
    (45,'silvia@test.com','oscar.correa@test.com','pamela.galindo@test.com'),
    (46,'tomas@test.com','pedro.herrera@test.com','perla.mendoza@test.com'),
    (47,'ursula@test.com','ramiro.burgos@test.com','rebeca.chavez@test.com'),
    (48,'vicente@test.com','renata.dzul@test.com','roberto.gamboa@test.com'),
    (49,'ximena@test.com','ruben.izquierdo@test.com','sandra.arias@test.com'),
    (50,'yolanda@test.com','santiago.calderon@test.com','teresa.colli@test.com')
;

-- Usuarios REGISTERED existentes: solo se referencian como interesados o ex inquilinos.
EXECUTE 'CREATE TEMP ' || 'TABLE seed_reg_map (n int, email text) ON COMMIT DROP';
INSERT INTO seed_reg_map VALUES
    (1,'german@test.com'),
    (2,'ana@test.com'),
    (3,'luis@test.com'),
    (4,'maria@test.com'),
    (5,'carlos@test.com'),
    (6,'sofia@test.com'),
    (7,'diego@test.com'),
    (8,'valeria@test.com'),
    (9,'jorge@test.com'),
    (10,'lucia@test.com'),
    (11,'pablo@test.com'),
    (12,'elena@test.com'),
    (13,'miguel@test.com'),
    (14,'paula@test.com'),
    (15,'andres@test.com')
;

    SELECT string_agg(e.email, ', ') INTO missing
    FROM (SELECT lh_email AS email FROM seed_map UNION ALL SELECT t1_email FROM seed_map
          UNION ALL SELECT t2_email FROM seed_map UNION ALL SELECT email FROM seed_reg_map) e
    WHERE NOT EXISTS (SELECT 1 FROM roomies.users u WHERE lower(u.email) = e.email);
    IF missing IS NOT NULL THEN
        RAISE EXCEPTION 'Faltan usuarios en roomies.users (corre antes seed_01_tenants.sql): %', missing;
    END IF;

    SELECT string_agg(m.lh_email, ', ') INTO missing
    FROM seed_map m
    WHERE NOT EXISTS (SELECT 1 FROM roomies.users u
                      JOIN roomies.properties p ON p.titular_user_id = u.id
                      JOIN roomies.listings l ON l.property_id = p.id
                      WHERE lower(u.email) = m.lh_email);
    IF missing IS NOT NULL THEN
        RAISE EXCEPTION 'Estos leaseholders no tienen propiedad con listing: %', missing;
    END IF;

    SELECT string_agg(m.lh_email, ', ') INTO missing
    FROM seed_map m
    WHERE NOT EXISTS (SELECT 1 FROM roomies.users u
                      JOIN roomies.listings l ON l.titular_user_id = u.id OR l.property_id IN
                           (SELECT id FROM roomies.properties WHERE titular_user_id = u.id)
                      JOIN roomies.listing_shared_services s ON s.listing_id = l.id
                      WHERE lower(u.email) = m.lh_email);
    IF missing IS NOT NULL THEN
        RAISE EXCEPTION 'Estos leaseholders no tienen listing_shared_services: %', missing;
    END IF;

SELECT coalesce(array_agg(format('ALTER TABLE %s DISABLE TRIGGER %I', t.tgrelid::regclass, t.tgname)), '{}') INTO paused
FROM pg_catalog.pg_trigger t
JOIN pg_catalog.pg_class k ON k.oid = t.tgrelid
JOIN pg_catalog.pg_namespace n ON n.oid = k.relnamespace
WHERE n.nspname = 'roomies' AND t.tgenabled = 'O' AND t.tgname IN ('trg_notify_event', 'trg_notifications_push');
FOREACH tg IN ARRAY paused LOOP
    EXECUTE tg;
END LOOP;

EXECUTE 'CREATE TEMP ' || 'TABLE h ON COMMIT DROP AS ' || $q$
SELECT m.n, x.*,
       lh.id AS lh_id, lh.name AS lh_name, split_part(lh.name, ' ', 1) AS lh_first,
       t1.id AS t1_id, split_part(t1.name, ' ', 1) AS t1_first,
       t2.id AS t2_id, split_part(t2.name, ' ', 1) AS t2_first,
       CURRENT_DATE - (90 + m.n * 5) AS t1_joined,
       CURRENT_DATE - (60 + m.n * 3) AS t2_joined
FROM seed_map m
JOIN roomies.users lh ON lower(lh.email) = m.lh_email
JOIN roomies.users t1 ON lower(t1.email) = m.t1_email
JOIN roomies.users t2 ON lower(t2.email) = m.t2_email
CROSS JOIN LATERAL (
    SELECT p.id AS property_id, p.name AS property_name, coalesce(p.zone, p.city) AS zone,
           l.id AS listing_id, l.title AS listing_title, coalesce(l.price, 3000) AS price
    FROM roomies.properties p
    JOIN roomies.listings l ON l.property_id = p.id
    WHERE p.titular_user_id = lh.id
    ORDER BY EXISTS (SELECT 1 FROM roomies.listing_shared_services s WHERE s.listing_id = l.id) DESC,
             p.created_at, l.created_at, l.id
    LIMIT 1
) x
$q$;

-- Tenants en filas: slot 1 y 2 de cada casa
EXECUTE 'CREATE TEMP ' || 'TABLE t ON COMMIT DROP AS ' || $q$
SELECT h.n, 1 AS slot, h.t1_id AS user_id, h.t1_first AS first, h.t1_joined AS joined FROM h
UNION ALL
SELECT h.n, 2, h.t2_id, h.t2_first, h.t2_joined FROM h
$q$;

EXECUTE 'CREATE TEMP ' || 'TABLE r ON COMMIT DROP AS ' || $q$
SELECT m.n, u.id AS user_id, split_part(u.name, ' ', 1) AS first
FROM seed_reg_map m JOIN roomies.users u ON lower(u.email) = m.email
$q$;

-- Ex inquilinos: REGISTERED 11..15 vivieron en las casas 5, 15, 25, 35 y 45
EXECUTE 'CREATE TEMP ' || 'TABLE ex ON COMMIT DROP AS ' || $q$
SELECT r.user_id, r.first, h.n, h.property_id, h.listing_id, h.lh_id, h.price,
       CURRENT_DATE - (500 + h.n) AS joined, CURRENT_DATE - (300 + h.n) AS left_on,
       (ARRAY['Cambio de trabajo a otra ciudad', 'Término del contrato', 'Se mudó con su pareja',
              'Terminó sus estudios', 'Buscó un lugar más cerca del trabajo'])[r.n - 10] AS reason
FROM r JOIN h ON h.n = (r.n - 11) * 10 + 5
WHERE r.n BETWEEN 11 AND 15
$q$;

-- Interesados: kind 1 contactado, 2 invitado, 3 declinado por el titular, 4 rechazo la invitacion
EXECUTE 'CREATE TEMP ' || 'TABLE ap ON COMMIT DROP AS ' || $q$
SELECT r.n AS rn, k AS kind, r.user_id, r.first, h.n, h.listing_id, h.listing_title, h.property_id, h.lh_id, h.lh_first, h.price, h.zone,
       now() - make_interval(days => k * 4 + r.n, hours => r.n) AS applied_at
FROM r CROSS JOIN generate_series(1, 4) k
JOIN h ON h.n = (r.n * 3 + k * 11) % 50 + 1
WHERE k < 4 OR r.n <= 6
$q$;

-- ------------------------------------------------------------------- Ocupantes
INSERT INTO roomies.house_occupants (id, property_id, user_id, role, status, joined_at, exit_date, exit_reason)
SELECT pg_temp.sid('occ:lh:' || n), property_id, lh_id, 'LEASEHOLDER'::roomies.occupant_role,
       'activo'::roomies.occupant_status, CURRENT_DATE - (700 + n), NULL::date, NULL::text
FROM h
UNION ALL
SELECT pg_temp.sid('occ:t:' || t.n || ':' || t.slot), h.property_id, t.user_id, 'TENANT',
       CASE WHEN t.slot = 2 AND t.n % 7 = 0 THEN 'salida_propuesta' ELSE 'activo' END::roomies.occupant_status,
       t.joined,
       CASE WHEN t.slot = 2 AND t.n % 14 = 7 THEN CURRENT_DATE + 20 + t.n % 10 END,
       CASE WHEN t.slot = 2 AND t.n % 14 = 7 THEN 'Salida acordada entre ambas partes' END
FROM t JOIN h USING (n)
UNION ALL
SELECT pg_temp.sid('occ:ex:' || n), property_id, user_id, 'TENANT', 'finalizado', joined, left_on, reason
FROM ex
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------- Solicitudes de salida
-- Casas 14, 28, 42: pendientes. Casas 7, 21, 35, 49: acordadas.
INSERT INTO roomies.exit_requests (id, property_id, tenant_user_id, initiated_by, reason, proposed_date,
                                   tenant_accepted, titular_accepted, status, confirmed_at, created_at)
SELECT pg_temp.sid('exit:' || n), property_id, t2_id,
       CASE WHEN n % 4 = 0 THEN 'titular' ELSE 'inquilino' END::roomies.exit_initiator,
       CASE WHEN n % 4 = 0 THEN 'Necesito el cuarto para un familiar a partir del próximo mes.'
            ELSE 'Me cambio a un departamento más cerca de mi trabajo.' END,
       CURRENT_DATE + 20 + n % 10,
       n % 14 = 7 OR n % 4 <> 0,
       n % 14 = 7 OR n % 4 = 0,
       CASE WHEN n % 14 = 7 THEN 'acordada' ELSE 'pendiente' END::roomies.exit_request_status,
       CASE WHEN n % 14 = 7 THEN now() - interval '1 day' END,
       now() - interval '4 days'
FROM h WHERE n % 7 = 0
UNION ALL
SELECT pg_temp.sid('exit:cancel:' || n), property_id, t1_id, 'inquilino',
       'Tenía una oferta de trabajo en Mérida, pero al final me quedo.', CURRENT_DATE - 5,
       true, false, 'cancelada', NULL, now() - interval '25 days'
FROM h WHERE n % 10 = 3
UNION ALL
SELECT pg_temp.sid('exit:ex:' || n), property_id, user_id, 'inquilino', reason, left_on,
       true, true, 'acordada', left_on - interval '15 days', left_on - interval '20 days'
FROM ex
ON CONFLICT DO NOTHING;

-- ------------------------------------------------- Solicitudes e invitaciones
INSERT INTO roomies.applications (id, listing_id, applicant_user_id, status, created_at, updated_at)
SELECT pg_temp.sid('app:t:' || t.n || ':' || t.slot), h.listing_id, t.user_id, 'aceptado'::roomies.application_status,
       t.joined - interval '15 days', t.joined - interval '8 days'
FROM t JOIN h USING (n)
UNION ALL
SELECT pg_temp.sid('app:ex:' || n), listing_id, user_id, 'aceptado', joined - interval '15 days', joined - interval '8 days'
FROM ex
UNION ALL
SELECT pg_temp.sid('app:r:' || rn || ':' || kind), listing_id, user_id,
       (ARRAY['contactado', 'invitado', 'declinado', 'declinado'])[kind]::roomies.application_status,
       applied_at, applied_at + interval '1 day'
FROM ap
ON CONFLICT DO NOTHING;

INSERT INTO roomies.declined_applications (id, application_id, listing_id, titular_user_id, applicant_user_id, reason_notice, declined_at)
SELECT pg_temp.sid('decl:' || ap.rn), a.id, ap.listing_id, ap.lh_id, ap.user_id,
       (ARRAY['Gracias por tu interés. Ya elegimos a otra persona para el cuarto.',
              'Por ahora buscamos a alguien que pueda quedarse al menos un año.',
              'La fecha de mudanza que propones no coincide con la disponibilidad.',
              'En esta casa no podemos recibir mascotas. Te deseamos suerte en tu búsqueda.',
              'Buscamos a alguien con horario de día para coincidir con la casa.'])[ap.rn % 5 + 1],
       ap.applied_at + interval '1 day'
FROM ap JOIN roomies.applications a ON a.listing_id = ap.listing_id AND a.applicant_user_id = ap.user_id
WHERE ap.kind = 3
ON CONFLICT DO NOTHING;

INSERT INTO roomies.invitations (id, listing_id, titular_user_id, recipient_user_id, proposed_move_in_date, welcome_message,
                                 agreed_monthly_price, agreed_deposit, agreed_minimum_stay_months, agreed_payment_due_day,
                                 status, responded_at, created_at)
SELECT pg_temp.sid('inv:t:' || t.n || ':' || t.slot), h.listing_id, h.lh_id, t.user_id, t.joined,
       '¡Hola ' || t.first || '! Nos dio gusto conocerte. Te esperamos en casa.',
       h.price, h.price, (ARRAY[6, 12, 3])[t.n % 3 + 1], 5,
       'aceptada'::roomies.invitation_status, t.joined - interval '8 days', t.joined - interval '10 days'
FROM t JOIN h USING (n)
UNION ALL
SELECT pg_temp.sid('inv:ex:' || n), listing_id, lh_id, user_id, joined, '¡Te damos la bienvenida, ' || first || '!',
       price, price, 6, 5, 'aceptada', joined - interval '8 days', joined - interval '10 days'
FROM ex
UNION ALL
SELECT pg_temp.sid('inv:r:' || rn || ':' || kind), listing_id, lh_id, user_id, CURRENT_DATE + 10 + rn,
       'Hola ' || first || ', nos gustaría que vivieras con nosotros. Revisa las condiciones y cuéntame.',
       price, price, 6, 5,
       CASE kind WHEN 2 THEN 'pendiente' ELSE 'rechazada' END::roomies.invitation_status,
       CASE kind WHEN 4 THEN applied_at + interval '1 day' END,
       applied_at + interval '12 hours'
FROM ap WHERE kind IN (2, 4)
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------- Chats
-- who: 0 titular, 1 tenant 1 o interesado, 2 tenant 2
EXECUTE 'CREATE TEMP ' || 'TABLE script (kind text, v int, seq int, who int, txt text) ON COMMIT DROP';
INSERT INTO script VALUES
    ('group',0,1,0,'Buenos días a los dos. Ya llegó el recibo de este mes, lo subo en Pagos.'),
    ('group',0,2,1,'Gracias, hoy por la tarde hago mi parte.'),
    ('group',0,3,2,'Yo lo pago mañana que me depositan.'),
    ('group',0,4,0,'Perfecto, sin problema.'),
    ('group',0,5,1,'Listo, ya subí mi comprobante.'),
    ('group',1,1,2,'¿Alguien más se quedó sin agua caliente?'),
    ('group',1,2,1,'Sí, desde anoche sale fría.'),
    ('group',1,3,0,'Ya hablé con el técnico, viene mañana a las 10.'),
    ('group',1,4,2,'Yo estoy en casa a esa hora, le abro.'),
    ('group',1,5,0,'Mil gracias, me avisas cuando termine.'),
    ('group',2,1,1,'Este sábado quiero invitar a unos amigos a cenar, ¿les parece bien?'),
    ('group',2,2,0,'Claro, solo que no pase de las 11.'),
    ('group',2,3,2,'Por mí está bien, igual y me sumo.'),
    ('group',2,4,1,'¡Va! Preparo tacos para todos.'),
    ('group',3,1,0,'Recuerden que esta semana toca limpiar la cocina a fondo.'),
    ('group',3,2,2,'Yo me encargo del refrigerador.'),
    ('group',3,3,1,'Entonces yo hago la estufa y el piso.'),
    ('group',3,4,0,'Excelente equipo. Yo saco la basura.'),
    ('group',4,1,2,'El internet está muy lento hoy.'),
    ('group',4,2,0,'Reinicié el módem, ¿mejoró?'),
    ('group',4,3,2,'Sí, ya quedó. Gracias.'),
    ('group',4,4,1,'¿Y si contratamos un plan más rápido?'),
    ('group',4,5,0,'Lo reviso y les mando una propuesta con el costo.'),
    ('tenant',0,1,1,'Hola, ya te transferí la renta de este mes.'),
    ('tenant',0,2,0,'¡Gracias! En un rato la confirmo.'),
    ('tenant',0,3,1,'Perfecto, quedo al pendiente.'),
    ('tenant',1,1,0,'¿Cómo te has sentido en la casa?'),
    ('tenant',1,2,1,'Muy bien, el cuarto es muy cómodo.'),
    ('tenant',1,3,0,'Me da gusto. Cualquier cosa me dices.'),
    ('tenant',2,1,1,'La chapa de mi puerta se está atorando.'),
    ('tenant',2,2,0,'Hoy en la tarde paso a revisarla.'),
    ('tenant',2,3,1,'Súper, llego a las 6.'),
    ('tenant',2,4,0,'Nos vemos a esa hora entonces.'),
    ('lead',0,1,1,'Hola, vi tu anuncio. ¿El cuarto sigue disponible?'),
    ('lead',0,2,0,'¡Hola! Sí, sigue disponible. ¿Para cuándo lo necesitas?'),
    ('lead',0,3,1,'Para principios del próximo mes.'),
    ('lead',0,4,0,'Me funciona. ¿Quieres venir a verlo esta semana?'),
    ('lead',1,1,1,'Buenas tardes, ¿el precio incluye los servicios?'),
    ('lead',1,2,0,'Se pagan aparte y se dividen entre todos. Están en el anuncio.'),
    ('lead',1,3,1,'Entendido. ¿Aceptan mascotas?'),
    ('lead',2,1,1,'Hola, trabajo cerca de la zona y me interesa el cuarto.'),
    ('lead',2,2,0,'¡Qué bien! Cuéntame un poco de ti.'),
    ('lead',2,3,1,'Trabajo de lunes a viernes, soy una persona tranquila y no fumo.'),
    ('lead',2,4,0,'Suena perfecto para la casa. ¿Puedes venir el sábado?'),
    ('lead',2,5,1,'Sí, a las 11 me queda bien.');

EXECUTE 'CREATE TEMP ' || 'TABLE c ON COMMIT DROP AS ' || $q$
SELECT pg_temp.sid('chat:group:' || n) AS id, 'group' AS kind, n % 5 AS v, n AS k,
       property_id, NULL::uuid AS listing_id, left('Casa de ' || lh_first || ' · ' || zone, 120) AS name,
       lh_id AS u0, t1_id AS u1, t2_id AS u2,
       t2_joined::timestamptz AS started, now() - make_interval(hours => n % 60 + 1, mins => n) AS last_at
FROM h
UNION ALL
SELECT pg_temp.sid('chat:tenant:' || n), 'tenant', n % 3, n, property_id, listing_id, NULL, lh_id, t1_id, NULL,
       t1_joined::timestamptz, now() - make_interval(hours => (n * 5) % 90 + 2, mins => n)
FROM h
UNION ALL
SELECT pg_temp.sid('chat:lead:' || rn || ':' || kind), 'lead', (rn + kind) % 3, rn + kind, property_id, listing_id, NULL,
       lh_id, user_id, NULL, applied_at, applied_at + interval '10 hours'
FROM ap
$q$;

-- user_id: quien inicio el chat (el titular en los grupos)
INSERT INTO roomies.chats (id, property_id, listing_id, is_group, name, created_at, updated_at, user_id)
SELECT id, property_id, listing_id, kind = 'group', name, started, last_at, CASE kind WHEN 'group' THEN u0 ELSE u1 END FROM c
ON CONFLICT DO NOTHING;

INSERT INTO roomies.chat_messages (id, chat_id, sender_user_id, text, sent_at)
SELECT pg_temp.sid('msg:' || c.id || ':' || s.seq), c.id,
       CASE s.who WHEN 0 THEN c.u0 WHEN 1 THEN c.u1 ELSE c.u2 END, s.txt,
       c.last_at - make_interval(mins => 9 * (max(s.seq) OVER (PARTITION BY c.id) - s.seq))
FROM c JOIN script s ON s.kind = c.kind AND s.v = c.v
ON CONFLICT DO NOTHING;

-- Unos leyeron todo; otros, hasta su propio ultimo mensaje (NULL si nunca escribieron).
INSERT INTO roomies.chat_participants (id, chat_id, user_id, joined_at, last_read_at)
SELECT pg_temp.sid('part:' || c.id || ':' || p.who), c.id, p.uid, c.started,
       CASE WHEN (c.k + p.who) % 3 = 0 THEN c.last_at
            ELSE c.last_at - make_interval(mins => 9 * (s.last_seq - s.own_seq)) END
FROM c
CROSS JOIN LATERAL (VALUES (0, c.u0), (1, c.u1), (2, c.u2)) AS p(who, uid)
CROSS JOIN LATERAL (SELECT max(seq) AS last_seq, max(seq) FILTER (WHERE who = p.who) AS own_seq
                    FROM script WHERE kind = c.kind AND v = c.v) s
WHERE p.uid IS NOT NULL
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------------ Pagos compartidos
-- mode: 0 mes pasado (todo validado), 1 renta actual, 2 renta proxima, 3 servicio
EXECUTE 'CREATE TEMP ' || 'TABLE pay ON COMMIT DROP AS ' || $q$
SELECT pg_temp.sid('pay:rent:' || h.n || ':' || m.mode) AS id, h.n, m.mode, 0 AS idx,
       'Renta ' || (ARRAY['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre',
                          'octubre','noviembre','diciembre'])[extract(month FROM m.due)::int] AS name,
       h.price * 2 AS total, m.due, m.due - 10 AS created_on
FROM h CROSS JOIN LATERAL (
    SELECT mode, (date_trunc('month', CURRENT_DATE) + make_interval(months => mode - 1))::date + 4 AS due
    FROM generate_series(0, 2) mode) m
UNION ALL
SELECT pg_temp.sid('pay:svc:' || h.n || ':' || s.idx), h.n, 3, s.idx::int, s.name, s.amount,
       CURRENT_DATE + (s.idx * 4)::int - 2 + h.n % 3, CURRENT_DATE - 6
FROM h JOIN LATERAL (
    SELECT name, amount, row_number() OVER (ORDER BY name, id) AS idx
    FROM roomies.listing_shared_services WHERE listing_id = h.listing_id) s ON true
$q$;

INSERT INTO roomies.shared_payments (id, property_id, created_by_user_id, name, total_amount, due_date, created_at)
SELECT p.id, h.property_id, h.lh_id, p.name, p.total, p.due, least(p.created_on::timestamptz, now() - interval '1 day')
FROM pay p JOIN h USING (n)
ON CONFLICT DO NOTHING;

-- Renta: mitad cada tenant. Servicios: entre tres; el titular absorbe los centavos.
-- El trigger de la tabla calcula status a partir de las dos confirmaciones.
INSERT INTO roomies.shared_payment_shares (id, shared_payment_id, user_id, amount, tenant_confirmed, titular_confirmed,
                                           evidence_url, evidence_file_name, tenant_reported_at, titular_confirmed_at, created_at)
SELECT pg_temp.sid('share:' || p.id || ':' || w.who), p.id, w.uid, w.amount, f.tc, f.lc,
       CASE WHEN f.tc AND w.who > 0 THEN 'https://picsum.photos/seed/pago-' || p.n || '-' || p.mode || '-' || p.idx || '-' || w.who || '/600/800' END,
       CASE WHEN f.tc AND w.who > 0 THEN 'comprobante_' || p.n || '_' || p.mode || p.idx || w.who || '.jpg' END,
       CASE WHEN f.tc THEN f.at END,
       CASE WHEN f.lc THEN f.at + interval '3 hours' END,
       least(p.created_on::timestamptz, now() - interval '1 day')
FROM pay p JOIN h USING (n)
CROSS JOIN LATERAL (VALUES
    (0, h.lh_id, CASE WHEN p.mode = 3 THEN p.total - 2 * round(p.total / 3, 2) END),
    (1, h.t1_id, CASE WHEN p.mode = 3 THEN round(p.total / 3, 2) ELSE h.price END),
    (2, h.t2_id, CASE WHEN p.mode = 3 THEN round(p.total / 3, 2) ELSE h.price END)) AS w(who, uid, amount)
CROSS JOIN LATERAL (SELECT
    p.mode = 0 OR (p.mode = 3 AND w.who = 0) OR (p.mode IN (1, 3) AND (p.n + w.who + p.idx) % 4 IN (1, 3)) AS tc,
    p.mode = 0 OR (p.mode = 3 AND w.who = 0) OR (p.mode IN (1, 3) AND (p.n + w.who + p.idx) % 4 IN (2, 3)) AS lc,
    CASE WHEN p.mode = 0 THEN p.due - interval '1 day' ELSE now() - make_interval(hours => 4 + p.n % 12) END AS at) f
WHERE w.amount IS NOT NULL
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------- Cambios de precio
-- Casas pares, sobre su primer servicio. Las casas multiplo de 4 pasaron por una ronda previa.
EXECUTE 'CREATE TEMP ' || 'TABLE pr ON COMMIT DROP AS ' || $q$
SELECT p.n, p.id AS pay_id, p.name, p.total, (p.n / 2) % 3 AS st, CASE WHEN p.n % 4 = 0 THEN 2 ELSE 1 END AS round,
       h.lh_id, h.t1_id, h.t2_id
FROM pay p JOIN h USING (n) WHERE p.mode = 3 AND p.idx = 1 AND p.n % 2 = 0
$q$;

INSERT INTO roomies.price_change_proposals (id, shared_payment_id, proposed_by_user_id, current_total, proposed_total,
                                            round_number, comment, evidence_url, status, created_at, updated_at)
SELECT pg_temp.sid('prop:' || n || ':' || round), pay_id, lh_id,
       CASE st WHEN 1 THEN round(total * 0.85) ELSE total END,
       CASE st WHEN 1 THEN total ELSE round(total * 1.20) END,
       round, 'El proveedor actualizó la tarifa de ' || name || '. Adjunto el recibo.',
       'https://picsum.photos/seed/tarifa-' || n || '/600/800',
       (ARRAY['en_negociacion', 'aceptada', 'cancelada'])[st + 1]::roomies.price_proposal_status,
       now() - interval '3 days', now() - interval '1 day'
FROM pr
UNION ALL
SELECT pg_temp.sid('prop:' || n || ':1'), pay_id, lh_id,
       CASE st WHEN 1 THEN round(total * 0.85) ELSE total END,
       CASE st WHEN 1 THEN round(total * 1.10) ELSE round(total * 1.35) END,
       1, 'Primera propuesta por el aumento de ' || name || '.', NULL, 'cancelada',
       now() - interval '5 days', now() - interval '3 days'
FROM pr WHERE round = 2
ON CONFLICT DO NOTHING;

INSERT INTO roomies.price_change_proposal_responses (id, proposal_id, user_id, action, note, responded_at)
SELECT pg_temp.sid('resp:' || n || ':' || round || ':' || w.who), pg_temp.sid('prop:' || n || ':' || round), w.uid,
       CASE WHEN st = 1 OR (st = 0 AND w.who = 1) THEN 'aceptado' ELSE 'aclaracion_solicitada' END::roomies.price_response_action,
       CASE WHEN st = 1 OR (st = 0 AND w.who = 1) THEN NULL ELSE '¿Podrías compartir el desglose del aumento?' END,
       now() - make_interval(days => 1, hours => w.who)
FROM pr CROSS JOIN LATERAL (VALUES (1, t1_id), (2, t2_id)) AS w(who, uid)
UNION ALL
SELECT pg_temp.sid('resp:' || n || ':1:2'), pg_temp.sid('prop:' || n || ':1'), t2_id, 'aclaracion_solicitada',
       'Me parece mucho aumento de un mes a otro. ¿Podemos revisarlo?', now() - interval '4 days'
FROM pr WHERE round = 2
ON CONFLICT DO NOTHING;

-- --------------------------------------------------------------------- Tareas
INSERT INTO roomies.tasks (id, property_id, title, assigned_to_user_id, done, done_at, created_at)
SELECT pg_temp.sid('task:' || h.n || ':' || i), h.property_id,
       (ARRAY['Sacar la basura', 'Limpiar la cocina', 'Lavar el baño', 'Barrer la sala', 'Regar las plantas',
              'Limpiar el refrigerador', 'Comprar garrafones de agua', 'Trapear los pasillos',
              'Ordenar el área de lavado', 'Comprar artículos de limpieza'])[(h.n + i * 3) % 10 + 1],
       CASE (h.n + i) % 3 WHEN 0 THEN h.lh_id WHEN 1 THEN h.t1_id ELSE h.t2_id END,
       d.done, CASE WHEN d.done THEN now() - make_interval(hours => 5 * i + h.n % 7) END,
       now() - make_interval(days => 3 + i)
FROM h CROSS JOIN generate_series(1, 6) i
CROSS JOIN LATERAL (SELECT (h.n + i) % 5 < 2 AS done) d
ON CONFLICT DO NOTHING;

-- -------------------------------------------------------------------- Eventos
INSERT INTO roomies.events (id, property_id, created_by_user_id, title, event_date, event_time, is_completed, created_at)
SELECT pg_temp.sid('event:' || h.n || ':' || i), h.property_id,
       CASE (h.n + i) % 3 WHEN 0 THEN h.t1_id WHEN 1 THEN h.lh_id ELSE h.t2_id END,
       (ARRAY['Cena de la casa', 'Junta mensual de roomies', 'Noche de películas', 'Limpieza general',
              'Cumpleaños en la terraza', 'Visita del técnico de gas', 'Carne asada'])[(h.n + i * 2) % 7 + 1],
       CURRENT_DATE + (ARRAY[-9, 0, 4, 15])[i] + CASE WHEN i = 2 THEN 0 ELSE h.n % 4 END,
       (ARRAY['8:00 pm', '7:30 pm', '10:00 am', '6:00 pm'])[(h.n + i) % 4 + 1],
       i = 1, now() - interval '12 days'
FROM h CROSS JOIN generate_series(1, 4) i
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------- Incidencias
EXECUTE 'CREATE TEMP ' || 'TABLE it (k int, category text, title text, descr text, mode text, amount numeric, freq text, occ int) ON COMMIT DROP';
INSERT INTO it VALUES
    (0, 'Mantenimiento', 'Fuga en el lavabo', 'Gotea la llave del lavabo del baño compartido.', 'unico', 450, NULL, NULL),
    (1, 'Accidente', 'Vidrio roto en la sala', 'Se rompió el vidrio de una ventana con el viento. Nadie salió lastimado.', 'ninguno', NULL, NULL, NULL),
    (2, 'Servicio nuevo', 'Contratar streaming', 'Propuesta para compartir una cuenta de streaming entre todos.', 'recurrente', 299, 'mensual', 6),
    (3, 'Multa', 'Multa por basura fuera de horario', 'El municipio dejó una multa por sacar la basura antes de tiempo.', 'unico', 600, NULL, NULL),
    (4, 'Servicio nuevo', 'Limpieza semanal', 'Contratar a una persona para limpiar las áreas comunes.', 'recurrente', 350, 'semanal', 8),
    (5, 'Mantenimiento', 'Aire acondicionado no enfría', 'El equipo enciende pero no enfría. Hay que darle servicio.', 'unico', 850, NULL, NULL);

INSERT INTO roomies.incidents (id, property_id, reported_by_user_id, title, category, description, status, payment_mode,
                               amount, due_date, frequency, occurrences, resolved_at, created_at)
SELECT pg_temp.sid('inc:' || h.n || ':' || i), h.property_id,
       CASE (h.n + i) % 3 WHEN 0 THEN h.lh_id WHEN 1 THEN h.t2_id ELSE h.t1_id END,
       it.title, it.category::roomies.incident_category, it.descr,
       CASE WHEN i = 1 THEN 'resuelto' ELSE 'abierto' END::roomies.incident_status,
       it.mode::roomies.incident_payment_mode, it.amount,
       CASE WHEN it.mode <> 'ninguno' THEN CURRENT_DATE + CASE WHEN i = 1 THEN -10 ELSE 7 + h.n % 5 END END,
       it.freq::roomies.incident_frequency, it.occ,
       CASE WHEN i = 1 THEN now() - interval '12 days' END,
       now() - CASE WHEN i = 1 THEN interval '20 days' ELSE make_interval(days => i, hours => h.n % 20) END
FROM h CROSS JOIN generate_series(1, 3) i
JOIN it ON it.k = (h.n + i * 2 + i / 3) % 6
ON CONFLICT DO NOTHING;

-- --------------------------------------------------------------------- Reseñas
EXECUTE 'CREATE TEMP ' || 'TABLE rv (target text, stars int, comment text) ON COMMIT DROP';
INSERT INTO rv VALUES
    ('titular', 5, 'Muy amable y siempre responde rápido. Todo claro desde el primer día.'),
    ('titular', 4, 'Buen trato y cuentas claras. A veces tarda un poco en contestar.'),
    ('titular', 3, 'Cumple con lo acordado, aunque las reparaciones tardaron más de lo esperado.'),
    ('titular', 2, 'Hubo varios cambios de último momento y poca comunicación.'),
    ('lugar', 5, 'Casa limpia, tranquila y muy bien ubicada. Totalmente recomendable.'),
    ('lugar', 4, 'Cuarto cómodo y con buena luz. Se escucha algo de ruido de la calle.'),
    ('lugar', 3, 'Está bien por el precio, pero a la cocina le falta espacio.'),
    ('lugar', 1, 'La presión del agua fallaba seguido y tardaron en arreglarla.'),
    ('inquilino', 5, 'Excelente roomie: puntual con los pagos y muy ordenado.'),
    ('inquilino', 4, 'Buena convivencia y respeta las reglas de la casa.'),
    ('inquilino', 3, 'Cumple con los pagos, aunque hay que recordarle las tareas.'),
    ('inquilino', 2, 'Se atrasó varias veces con su parte de los servicios.');

INSERT INTO roomies.reviews (id, property_id, author_user_id, target_type, target_user_id, stars, comment, created_at)
SELECT pg_temp.sid('rev:' || q.key), q.property_id, q.author, q.target::roomies.review_target_type, q.target_user, rv.stars, rv.comment, q.at
FROM (
    SELECT 'lh:' || t.n || ':' || t.slot AS key, h.property_id, t.user_id AS author, 'titular' AS target, h.lh_id AS target_user,
           t.n + t.slot * 3 AS pick, now() - make_interval(days => t.n % 40 + t.slot) AS at
    FROM t JOIN h USING (n)
    UNION ALL
    SELECT 'place:' || t.n || ':' || t.slot, h.property_id, t.user_id, 'lugar', NULL, t.n * 3 + t.slot,
           now() - make_interval(days => t.n % 40 + t.slot)
    FROM t JOIN h USING (n)
    UNION ALL
    SELECT 'tenant:' || t.n || ':' || t.slot, h.property_id, h.lh_id, 'inquilino', t.user_id, t.n + t.slot * 2,
           now() - make_interval(days => t.n % 30 + t.slot)
    FROM t JOIN h USING (n)
    UNION ALL
    SELECT 'ex:lh:' || n, property_id, user_id, 'titular', lh_id, n, left_on + interval '2 days' FROM ex
    UNION ALL
    SELECT 'ex:place:' || n, property_id, user_id, 'lugar', NULL, n + 1, left_on + interval '2 days' FROM ex
    UNION ALL
    SELECT 'ex:tenant:' || n, property_id, lh_id, 'inquilino', user_id, n + 2, left_on + interval '3 days' FROM ex
) q
JOIN rv ON rv.target = q.target
       AND rv.stars = CASE WHEN q.pick % 10 < 5 THEN 5 WHEN q.pick % 10 < 8 THEN 4 WHEN q.pick % 10 = 8 THEN 3
                           WHEN q.target = 'lugar' THEN 1 ELSE 2 END
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------ Historial de vivienda
CREATE OR REPLACE FUNCTION pg_temp.mes(d date) RETURNS text LANGUAGE sql IMMUTABLE AS
$$ SELECT (ARRAY['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'])[extract(month FROM d)::int]
          || ' ' || extract(year FROM d)::int $$;

INSERT INTO roomies.tenant_residence_history (id, user_id, property_name, zone, period, exit_reason, created_at)
SELECT pg_temp.sid('hist:' || q.key || ':' || i), q.user_id,
       (ARRAY['Casa Bugambilias', 'Departamento Las Palmas', 'Casa Laguna', 'Residencia Bahía', 'Departamento Caribe',
              'Casa Manatí', 'Edificio Las Flores'])[(q.k + i * 3) % 7 + 1],
       (ARRAY['Zona Centro', 'Payo Obispo', 'Barrio Bravo', 'Zona Norte', 'Milenio', 'Jardines'])[(q.k + i) % 6 + 1],
       pg_temp.mes(q.until - i * 400) || ' - ' || pg_temp.mes(q.until - i * 400 + 370),
       (ARRAY['Fin de contrato', 'Cambio de trabajo', 'Buscaba un lugar más cerca de la escuela',
              'El dueño vendió la propiedad', 'Quería un cuarto más amplio'])[(q.k + i) % 5 + 1],
       (q.until - i * 400 + 370)::timestamptz
FROM (
    SELECT 't:' || n || ':' || slot AS key, user_id, n * 2 + slot AS k, joined AS until, 1 + n % 2 AS cnt FROM t
    UNION ALL
    SELECT 'r:' || n, user_id, n, CURRENT_DATE - 560, 1 FROM r
) q CROSS JOIN LATERAL generate_series(1, q.cnt) i
UNION ALL
SELECT pg_temp.sid('hist:ex:' || ex.n), ex.user_id, h.property_name, left(h.zone, 120),
       pg_temp.mes(ex.joined) || ' - ' || pg_temp.mes(ex.left_on), ex.reason, ex.left_on::timestamptz
FROM ex JOIN h USING (n)
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------------- Notificaciones
-- Mismas pantallas y claves que usa roomies.notify_event().
-- target_params lleva solo textos: la app lo decodifica como [String: String].
INSERT INTO roomies.notifications (id, user_id, kind, title, subtitle, is_read, target_screen, target_params, created_at)
SELECT pg_temp.sid('notif:' || q.key), q.user_id, q.kind::roomies.notification_kind, q.title, left(q.subtitle, 255),
       q.read,
       CASE q.kind WHEN 'chat' THEN 'chat' WHEN 'invite' THEN 'inbox' WHEN 'reject' THEN 'listing' WHEN 'pay' THEN 'payments'
                   WHEN 'cost' THEN 'payments' WHEN 'incident' THEN 'incidents' WHEN 'event' THEN 'planner'
                   WHEN 'task' THEN 'planner' WHEN 'exit' THEN 'roomies' END,
       q.params, now() - make_interval(hours => q.hrs, mins => q.k)
FROM (
    -- Titulares
    SELECT 'lh:chat:' || n AS key, lh_id AS user_id, 'chat' AS kind, 'Nuevo mensaje' AS title,
           t1_first || ' te escribió un mensaje.' AS subtitle, n % 3 = 0 AS read,
           jsonb_build_object('chat_id', pg_temp.sid('chat:tenant:' || n)::text) AS params, 2 + n % 20 AS hrs, n AS k FROM h
    UNION ALL
    SELECT 'lh:pay:' || n, lh_id, 'pay', 'Pago por confirmar', CASE WHEN n % 4 = 0 THEN t1_first ELSE t2_first END || ' reportó un pago. Revisa el comprobante.', n % 2 = 0,
           jsonb_build_object('payment_id', pg_temp.sid('pay:rent:' || n || ':1')::text), 6 + n % 24, n FROM h
    UNION ALL
    SELECT 'lh:incident:' || n, lh_id, 'incident', 'Nueva incidencia', 'Se reportó una incidencia en tu propiedad.', n % 4 = 0,
           jsonb_build_object('incident_id', pg_temp.sid('inc:' || n || ':2')::text), 40 + n % 20, n FROM h
    UNION ALL
    SELECT 'lh:review:' || n, lh_id, 'review', 'Nueva reseña', t1_first || ' dejó una reseña sobre ti.', n % 2 = 1,
           jsonb_build_object('property_id', property_id::text), 24 * (n % 40 + 4), n FROM h
    UNION ALL
    SELECT 'lh:exit:' || n, lh_id, 'exit', 'Solicitud de salida',
           t2_first || CASE WHEN n % 14 = 7 THEN ' y tú acordaron su fecha de salida.' ELSE ' tiene una salida en proceso.' END, false,
           jsonb_build_object('exit_request_id', pg_temp.sid('exit:' || n)::text), 20, n FROM h WHERE n % 7 = 0
    -- Tenants
    UNION ALL
    SELECT 't:chat:' || t.n || ':' || t.slot, t.user_id, 'chat', 'Mensaje en el grupo', 'Hay mensajes nuevos en el chat de la casa.', t.n % 3 = 1,
           jsonb_build_object('chat_id', pg_temp.sid('chat:group:' || t.n)::text), 1 + t.n % 22, t.n FROM t
    UNION ALL
    SELECT 't:pay:' || t.n || ':' || t.slot, t.user_id, 'pay', 'Renta próxima', 'Ya puedes ver la renta del próximo mes.', false,
           jsonb_build_object('payment_id', pg_temp.sid('pay:rent:' || t.n || ':2')::text), 5 + t.n % 18, t.n FROM t
    UNION ALL
    SELECT 't:task:' || t.n || ':' || t.slot, t.user_id, 'task', 'Tarea asignada', 'Tienes una tarea pendiente en casa.', t.n % 2 = 0,
           jsonb_build_object('task_id', pg_temp.sid('task:' || t.n || ':' || ((t.slot - t.n % 3 + 2) % 3 + 1))::text), 48 + t.n % 20, t.n FROM t JOIN h USING (n)
    UNION ALL
    SELECT 't:event:' || t.n || ':' || t.slot, t.user_id, 'event', 'Nuevo evento', 'Se agregó un evento al calendario de la casa.', t.n % 2 = 1,
           jsonb_build_object('event_id', pg_temp.sid('event:' || t.n || ':3')::text), 72 + t.n % 20, t.n FROM t
    UNION ALL
    SELECT 't:cost:' || t.n || ':' || t.slot, t.user_id, 'cost', 'Cambio de costo', 'Hay una propuesta de cambio para ' || pr.name || '.', false,
           jsonb_build_object('payment_id', pr.pay_id::text), 71, t.n FROM t JOIN pr USING (n)
    UNION ALL
    SELECT 't:review:' || t.n || ':' || t.slot, t.user_id, 'review', 'Nueva reseña', h.lh_first || ' dejó una reseña sobre ti.', true,
           jsonb_build_object('property_id', h.property_id::text), 24 * (t.n % 30 + 3), t.n FROM t JOIN h USING (n)
    -- Interesados
    UNION ALL
    SELECT 'r:' || rn || ':' || kind, user_id, (ARRAY['chat', 'invite', 'reject', 'invite'])[kind],
           (ARRAY['Nuevo mensaje', 'Tienes una invitación', 'Solicitud declinada', 'Invitación rechazada'])[kind],
           (ARRAY[lh_first || ' respondió tu mensaje.', lh_first || ' te invitó a vivir en ' || zone || '.',
                  'Tu solicitud en ' || zone || ' no fue aceptada.', 'Rechazaste la invitación de ' || lh_first || '.'])[kind],
           kind = 4 OR (kind = 3 AND rn % 2 = 0),
           CASE kind WHEN 1 THEN jsonb_build_object('chat_id', pg_temp.sid('chat:lead:' || rn || ':' || kind)::text)
                     WHEN 3 THEN jsonb_build_object('listing_id', listing_id::text)
                     ELSE jsonb_build_object('invitation_id', pg_temp.sid('inv:r:' || rn || ':' || kind)::text, 'listing_id', listing_id::text) END,
           24 * (kind * 4 + rn - 1), rn FROM ap
) q
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------- Fotos
-- Imagenes genericas; solo para listings que aun no tienen fotos.
INSERT INTO roomies.listing_photos (id, listing_id, photo_url, display_order, is_cover)
SELECT pg_temp.sid('photo:' || h.n || ':' || i), h.listing_id,
       'https://picsum.photos/seed/roomies-' || h.n || '-' || i || '/1200/800', i, i = 1
FROM h CROSS JOIN generate_series(1, 3) i
WHERE NOT EXISTS (SELECT 1 FROM roomies.listing_photos p WHERE p.listing_id = h.listing_id)
ON CONFLICT DO NOTHING;

-- Los triggers vuelven a quedar activos.
FOREACH tg IN ARRAY paused LOOP
    EXECUTE replace(tg, 'DISABLE', 'ENABLE');
END LOOP;

END $seed$;

-- Resumen
SELECT 'applications' AS tabla, count(*) AS filas FROM roomies.applications
UNION ALL SELECT 'chat_messages', count(*) FROM roomies.chat_messages
UNION ALL SELECT 'chat_participants', count(*) FROM roomies.chat_participants
UNION ALL SELECT 'chats', count(*) FROM roomies.chats
UNION ALL SELECT 'declined_applications', count(*) FROM roomies.declined_applications
UNION ALL SELECT 'events', count(*) FROM roomies.events
UNION ALL SELECT 'exit_requests', count(*) FROM roomies.exit_requests
UNION ALL SELECT 'house_occupants', count(*) FROM roomies.house_occupants
UNION ALL SELECT 'incidents', count(*) FROM roomies.incidents
UNION ALL SELECT 'invitations', count(*) FROM roomies.invitations
UNION ALL SELECT 'listing_photos', count(*) FROM roomies.listing_photos
UNION ALL SELECT 'notifications', count(*) FROM roomies.notifications
UNION ALL SELECT 'price_change_proposal_responses', count(*) FROM roomies.price_change_proposal_responses
UNION ALL SELECT 'price_change_proposals', count(*) FROM roomies.price_change_proposals
UNION ALL SELECT 'reviews', count(*) FROM roomies.reviews
UNION ALL SELECT 'shared_payment_shares', count(*) FROM roomies.shared_payment_shares
UNION ALL SELECT 'shared_payments', count(*) FROM roomies.shared_payments
UNION ALL SELECT 'tasks', count(*) FROM roomies.tasks
UNION ALL SELECT 'tenant_residence_history', count(*) FROM roomies.tenant_residence_history
ORDER BY 1;
