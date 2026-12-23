-- ============================================================================
-- seed_01_tenants.sql  ·  SOLO DATOS DE PRUEBA
-- Da de alta 100 usuarios TENANT (2 por leaseholder). Correr antes de seed_02.
-- No modifica ningun usuario existente. Se puede correr mas de una vez.
-- ============================================================================
-- Todo va en UN solo bloque DO: se aplica completo o no se aplica nada, y no
-- depende de que el editor conserve tablas temporales entre sentencias.
-- (Las tablas temporales se crean con EXECUTE para que el editor no intente
-- activarles RLS al final, cuando ya no existen.)
DO $seed$
DECLARE
    clash text;
BEGIN

EXECUTE 'CREATE TEMP ' || 'TABLE seed_t (
    name text, email text, nickname text, phone text,
    c1_name text, c1_relation text, c1_phone text,
    c2_name text, c2_relation text, c2_phone text,
    id uuid
) ON COMMIT DROP';

INSERT INTO seed_t (name, email, nickname, phone, c1_name, c1_relation, c1_phone, c2_name, c2_relation, c2_phone) VALUES
    ('Abril Acosta','abril.acosta@test.com','Abr','2005550001','Leticia Acosta','Madre','2005550101','Rogelio Acosta','Hermano','2005550102'),
    ('Agustin Caamal','agustin.caamal@test.com','Agus','2005550002','Victor Caamal','Padre','2005550103','Veronica Caamal','Hermana','2005550104'),
    ('Aitana Cocom','aitana.cocom@test.com','Aita','2005550003','Norma Cocom','Hermana','2005550105','Salvador Cocom','Tio','2005550106'),
    ('Alan Esquivel','alan.esquivel@test.com','Alancito','2005550004','Rogelio Esquivel','Hermano','2005550107','Alejandra Esquivel','Tia','2005550108'),
    ('Alberto Garza','alberto.garza@test.com','Beto','2005550005','Veronica Garza','Tia','2005550109','Ramon Garza','Primo','2005550110'),
    ('Alma Lara','alma.lara@test.com','Almita','2005550006','Salvador Lara','Tio','2005550111','Gabriela Lara','Prima','2005550112'),
    ('Alondra Avila','alondra.avila@test.com','Alon','2005550007','Alejandra Avila','Prima','2005550113','Rodolfo Colli','Amigo','2005550114'),
    ('Amelia Canul','amelia.canul@test.com','Amel','2005550008','Ramon Canul','Primo','2005550115','Leticia Estrada','Amiga','2005550116'),
    ('Angel Cordova','angel.cordova@test.com','Ang','2005550009','Gabriela Gil','Amiga','2005550117','Victor Cordova','Padre','2005550118'),
    ('Antonio Figueroa','antonio.figueroa@test.com','Tono','2005550010','Rodolfo Lugo','Amigo','2005550119','Norma Figueroa','Madre','2005550120'),
    ('Araceli Gongora','araceli.gongora@test.com','Arac','2005550011','Leticia Gongora','Madre','2005550121','Rogelio Gongora','Hermano','2005550122'),
    ('Armando Macias','armando.macias@test.com','Arma','2005550012','Victor Macias','Padre','2005550123','Veronica Macias','Hermana','2005550124'),
    ('Arturo Benitez','arturo.benitez@test.com','Artu','2005550013','Norma Benitez','Hermana','2005550125','Salvador Benitez','Tio','2005550126'),
    ('Aurora Carrillo','aurora.carrillo@test.com','Auro','2005550014','Rogelio Carrillo','Hermano','2005550127','Alejandra Carrillo','Tia','2005550128'),
    ('Axel Correa','axel.correa@test.com','Axelito','2005550015','Veronica Correa','Tia','2005550129','Ramon Correa','Primo','2005550130'),
    ('Barbara Galindo','barbara.galindo@test.com','Barb','2005550016','Salvador Galindo','Tio','2005550131','Gabriela Galindo','Prima','2005550132'),
    ('Benito Herrera','benito.herrera@test.com','Beni','2005550017','Alejandra Herrera','Prima','2005550133','Rodolfo Bravo','Amigo','2005550134'),
    ('Bernardo Mendoza','bernardo.mendoza@test.com','Bern','2005550018','Ramon Mendoza','Primo','2005550135','Leticia Casas','Amiga','2005550136'),
    ('Berta Burgos','berta.burgos@test.com','Ber','2005550019','Gabriela Cuevas','Amiga','2005550137','Victor Burgos','Padre','2005550138'),
    ('Blanca Chavez','blanca.chavez@test.com','Blan','2005550020','Rodolfo Gallardo','Amigo','2005550139','Norma Chavez','Madre','2005550140'),
    ('Brenda Dzul','brenda.dzul@test.com','Bren','2005550021','Leticia Dzul','Madre','2005550141','Rogelio Dzul','Hermano','2005550142'),
    ('Carla Gamboa','carla.gamboa@test.com','Car','2005550022','Victor Gamboa','Padre','2005550143','Veronica Gamboa','Hermana','2005550144'),
    ('Carolina Izquierdo','carolina.izquierdo@test.com','Caro','2005550023','Norma Izquierdo','Hermana','2005550145','Salvador Izquierdo','Tio','2005550146'),
    ('Catalina Arias','catalina.arias@test.com','Cata','2005550024','Rogelio Arias','Hermano','2005550147','Alejandra Arias','Tia','2005550148'),
    ('Cecilia Calderon','cecilia.calderon@test.com','Ceci','2005550025','Veronica Calderon','Tia','2005550149','Ramon Calderon','Primo','2005550150'),
    ('Clara Colli','clara.colli@test.com','Cla','2005550026','Salvador Colli','Tio','2005550151','Gabriela Colli','Prima','2005550152'),
    ('Claudia Estrada','claudia.estrada@test.com','Clau','2005550027','Alejandra Estrada','Prima','2005550153','Rodolfo Lara','Amigo','2005550154'),
    ('Cristian Gil','cristian.gil@test.com','Cris','2005550028','Ramon Gil','Primo','2005550155','Leticia Avila','Amiga','2005550156'),
    ('Damian Lugo','damian.lugo@test.com','Dami','2005550029','Gabriela Canul','Amiga','2005550157','Victor Lugo','Padre','2005550158'),
    ('Dario Balam','dario.balam@test.com','Dar','2005550030','Rodolfo Cordova','Amigo','2005550159','Norma Balam','Madre','2005550160'),
    ('David Cardenas','david.cardenas@test.com','Dav','2005550031','Leticia Cardenas','Madre','2005550161','Rogelio Cardenas','Hermano','2005550162'),
    ('Denisse Coronado','denisse.coronado@test.com','Deni','2005550032','Victor Coronado','Padre','2005550163','Veronica Coronado','Hermana','2005550164'),
    ('Dolores Franco','dolores.franco@test.com','Lola','2005550033','Norma Franco','Hermana','2005550165','Salvador Franco','Tio','2005550166'),
    ('Dulce Guzman','dulce.guzman@test.com','Dul','2005550034','Rogelio Guzman','Hermano','2005550167','Alejandra Guzman','Tia','2005550168'),
    ('Edgar Marquez','edgar.marquez@test.com','Edg','2005550035','Veronica Marquez','Tia','2005550169','Ramon Marquez','Primo','2005550170'),
    ('Efrain Bravo','efrain.bravo@test.com','Efra','2005550036','Salvador Bravo','Tio','2005550171','Gabriela Bravo','Prima','2005550172'),
    ('Elias Casas','elias.casas@test.com','Eli','2005550037','Alejandra Casas','Prima','2005550173','Rodolfo Galindo','Amigo','2005550174'),
    ('Emilia Cuevas','emilia.cuevas@test.com','Emil','2005550038','Ramon Cuevas','Primo','2005550175','Leticia Herrera','Amiga','2005550176'),
    ('Emilio Gallardo','emilio.gallardo@test.com','Emil','2005550039','Gabriela Mendoza','Amiga','2005550177','Victor Gallardo','Padre','2005550178'),
    ('Enrique Huerta','enrique.huerta@test.com','Quique','2005550040','Rodolfo Burgos','Amigo','2005550179','Norma Huerta','Madre','2005550180'),
    ('Ernesto Arias','ernesto.arias@test.com','Erne','2005550041','Leticia Arias','Madre','2005550181','Rogelio Arias','Hermano','2005550182'),
    ('Esteban Calderon','esteban.calderon@test.com','Este','2005550042','Victor Calderon','Padre','2005550183','Veronica Calderon','Hermana','2005550184'),
    ('Eva Colli','eva.colli@test.com','Evita','2005550043','Norma Colli','Hermana','2005550185','Salvador Colli','Tio','2005550186'),
    ('Ezequiel Estrada','ezequiel.estrada@test.com','Ezeq','2005550044','Rogelio Estrada','Hermano','2005550187','Alejandra Estrada','Tia','2005550188'),
    ('Fatima Gil','fatima.gil@test.com','Fati','2005550045','Veronica Gil','Tia','2005550189','Ramon Gil','Primo','2005550190'),
    ('Federico Lugo','federico.lugo@test.com','Fede','2005550046','Salvador Lugo','Tio','2005550191','Gabriela Lugo','Prima','2005550192'),
    ('Felipe Balam','felipe.balam@test.com','Feli','2005550047','Alejandra Balam','Prima','2005550193','Rodolfo Colli','Amigo','2005550194'),
    ('Fernando Cardenas','fernando.cardenas@test.com','Fer','2005550048','Ramon Cardenas','Primo','2005550195','Leticia Estrada','Amiga','2005550196'),
    ('Flor Coronado','flor.coronado@test.com','Florecita','2005550049','Gabriela Gil','Amiga','2005550197','Victor Coronado','Padre','2005550198'),
    ('Francisco Franco','francisco.franco@test.com','Paco','2005550050','Rodolfo Lugo','Amigo','2005550199','Norma Franco','Madre','2005550200'),
    ('Gael Guzman','gael.guzman@test.com','Gae','2005550051','Leticia Guzman','Madre','2005550201','Rogelio Guzman','Hermano','2005550202'),
    ('Genaro Marquez','genaro.marquez@test.com','Gena','2005550052','Victor Marquez','Padre','2005550203','Veronica Marquez','Hermana','2005550204'),
    ('Gerardo Bravo','gerardo.bravo@test.com','Gera','2005550053','Norma Bravo','Hermana','2005550205','Salvador Bravo','Tio','2005550206'),
    ('Gilberto Casas','gilberto.casas@test.com','Gilb','2005550054','Rogelio Casas','Hermano','2005550207','Alejandra Casas','Tia','2005550208'),
    ('Graciela Cuevas','graciela.cuevas@test.com','Grac','2005550055','Veronica Cuevas','Tia','2005550209','Ramon Cuevas','Primo','2005550210'),
    ('Guadalupe Gallardo','guadalupe.gallardo@test.com','Lupita','2005550056','Salvador Gallardo','Tio','2005550211','Gabriela Gallardo','Prima','2005550212'),
    ('Hugo Huerta','hugo.huerta@test.com','Hug','2005550057','Alejandra Huerta','Prima','2005550213','Rodolfo Bravo','Amigo','2005550214'),
    ('Humberto Acosta','humberto.acosta@test.com','Humb','2005550058','Ramon Acosta','Primo','2005550215','Leticia Casas','Amiga','2005550216'),
    ('Ignacio Caamal','ignacio.caamal@test.com','Nacho','2005550059','Gabriela Cuevas','Amiga','2005550217','Victor Caamal','Padre','2005550218'),
    ('Irene Cocom','irene.cocom@test.com','Ire','2005550060','Rodolfo Gallardo','Amigo','2005550219','Norma Cocom','Madre','2005550220'),
    ('Iris Esquivel','iris.esquivel@test.com','Iri','2005550061','Leticia Esquivel','Madre','2005550221','Rogelio Esquivel','Hermano','2005550222'),
    ('Ismael Garza','ismael.garza@test.com','Isma','2005550062','Victor Garza','Padre','2005550223','Veronica Garza','Hermana','2005550224'),
    ('Itzel Lara','itzel.lara@test.com','Itz','2005550063','Norma Lara','Hermana','2005550225','Salvador Lara','Tio','2005550226'),
    ('Javier Avila','javier.avila@test.com','Javi','2005550064','Rogelio Avila','Hermano','2005550227','Alejandra Avila','Tia','2005550228'),
    ('Jazmin Canul','jazmin.canul@test.com','Jazm','2005550065','Veronica Canul','Tia','2005550229','Ramon Canul','Primo','2005550230'),
    ('Jesus Cordova','jesus.cordova@test.com','Chuy','2005550066','Salvador Cordova','Tio','2005550231','Gabriela Cordova','Prima','2005550232'),
    ('Jose Figueroa','jose.figueroa@test.com','Pepe','2005550067','Alejandra Figueroa','Prima','2005550233','Rodolfo Lara','Amigo','2005550234'),
    ('Juan Gongora','juan.gongora@test.com','Juanito','2005550068','Ramon Gongora','Primo','2005550235','Leticia Avila','Amiga','2005550236'),
    ('Judith Macias','judith.macias@test.com','Judi','2005550069','Gabriela Canul','Amiga','2005550237','Victor Macias','Padre','2005550238'),
    ('Julian Benitez','julian.benitez@test.com','Juli','2005550070','Rodolfo Cordova','Amigo','2005550239','Norma Benitez','Madre','2005550240'),
    ('Karla Carrillo','karla.carrillo@test.com','Kar','2005550071','Leticia Carrillo','Madre','2005550241','Rogelio Carrillo','Hermano','2005550242'),
    ('Laura Correa','laura.correa@test.com','Lau','2005550072','Victor Correa','Padre','2005550243','Veronica Correa','Hermana','2005550244'),
    ('Leandro Galindo','leandro.galindo@test.com','Lean','2005550073','Norma Galindo','Hermana','2005550245','Salvador Galindo','Tio','2005550246'),
    ('Liliana Herrera','liliana.herrera@test.com','Lili','2005550074','Rogelio Herrera','Hermano','2005550247','Alejandra Herrera','Tia','2005550248'),
    ('Lorena Mendoza','lorena.mendoza@test.com','Lore','2005550075','Veronica Mendoza','Tia','2005550249','Ramon Mendoza','Primo','2005550250'),
    ('Luciana Burgos','luciana.burgos@test.com','Luci','2005550076','Salvador Burgos','Tio','2005550251','Gabriela Burgos','Prima','2005550252'),
    ('Magdalena Chavez','magdalena.chavez@test.com','Magd','2005550077','Alejandra Chavez','Prima','2005550253','Rodolfo Galindo','Amigo','2005550254'),
    ('Marco Dzul','marco.dzul@test.com','Mar','2005550078','Ramon Dzul','Primo','2005550255','Leticia Herrera','Amiga','2005550256'),
    ('Marina Gamboa','marina.gamboa@test.com','Mari','2005550079','Gabriela Mendoza','Amiga','2005550257','Victor Gamboa','Padre','2005550258'),
    ('Mario Izquierdo','mario.izquierdo@test.com','Mar','2005550080','Rodolfo Burgos','Amigo','2005550259','Norma Izquierdo','Madre','2005550260'),
    ('Martha Avila','martha.avila@test.com','Mart','2005550081','Leticia Avila','Madre','2005550261','Rogelio Avila','Hermano','2005550262'),
    ('Martin Canul','martin.canul@test.com','Mart','2005550082','Victor Canul','Padre','2005550263','Veronica Canul','Hermana','2005550264'),
    ('Mateo Cordova','mateo.cordova@test.com','Mat','2005550083','Norma Cordova','Hermana','2005550265','Salvador Cordova','Tio','2005550266'),
    ('Melissa Figueroa','melissa.figueroa@test.com','Meli','2005550084','Rogelio Figueroa','Hermano','2005550267','Alejandra Figueroa','Tia','2005550268'),
    ('Mireya Gongora','mireya.gongora@test.com','Mire','2005550085','Veronica Gongora','Tia','2005550269','Ramon Gongora','Primo','2005550270'),
    ('Nadia Macias','nadia.macias@test.com','Nad','2005550086','Salvador Macias','Tio','2005550271','Gabriela Macias','Prima','2005550272'),
    ('Noemi Benitez','noemi.benitez@test.com','Noe','2005550087','Alejandra Benitez','Prima','2005550273','Rodolfo Colli','Amigo','2005550274'),
    ('Omar Carrillo','omar.carrillo@test.com','Omarcito','2005550088','Ramon Carrillo','Primo','2005550275','Leticia Estrada','Amiga','2005550276'),
    ('Oscar Correa','oscar.correa@test.com','Osc','2005550089','Gabriela Gil','Amiga','2005550277','Victor Correa','Padre','2005550278'),
    ('Pamela Galindo','pamela.galindo@test.com','Pame','2005550090','Rodolfo Lugo','Amigo','2005550279','Norma Galindo','Madre','2005550280'),
    ('Pedro Herrera','pedro.herrera@test.com','Ped','2005550091','Leticia Herrera','Madre','2005550281','Rogelio Herrera','Hermano','2005550282'),
    ('Perla Mendoza','perla.mendoza@test.com','Per','2005550092','Victor Mendoza','Padre','2005550283','Veronica Mendoza','Hermana','2005550284'),
    ('Ramiro Burgos','ramiro.burgos@test.com','Rami','2005550093','Norma Burgos','Hermana','2005550285','Salvador Burgos','Tio','2005550286'),
    ('Rebeca Chavez','rebeca.chavez@test.com','Rebe','2005550094','Rogelio Chavez','Hermano','2005550287','Alejandra Chavez','Tia','2005550288'),
    ('Renata Dzul','renata.dzul@test.com','Rena','2005550095','Veronica Dzul','Tia','2005550289','Ramon Dzul','Primo','2005550290'),
    ('Roberto Gamboa','roberto.gamboa@test.com','Rober','2005550096','Salvador Gamboa','Tio','2005550291','Gabriela Gamboa','Prima','2005550292'),
    ('Ruben Izquierdo','ruben.izquierdo@test.com','Rub','2005550097','Alejandra Izquierdo','Prima','2005550293','Rodolfo Bravo','Amigo','2005550294'),
    ('Sandra Arias','sandra.arias@test.com','Sand','2005550098','Ramon Arias','Primo','2005550295','Leticia Casas','Amiga','2005550296'),
    ('Santiago Calderon','santiago.calderon@test.com','Santi','2005550099','Gabriela Cuevas','Amiga','2005550297','Victor Calderon','Padre','2005550298'),
    ('Teresa Colli','teresa.colli@test.com','Tere','2005550100','Rodolfo Gallardo','Amigo','2005550299','Norma Colli','Madre','2005550300')
;

-- UUID fijo por email: volver a correr el script no crea duplicados.
UPDATE seed_t SET id = extensions.uuid_generate_v5(extensions.uuid_ns_url(), 'roomies-seed:user:' || email);

    SELECT string_agg(t.email, ', ') INTO clash
    FROM seed_t t
    WHERE EXISTS (SELECT 1 FROM auth.users a WHERE lower(a.email) = t.email AND a.id <> t.id)
       OR EXISTS (SELECT 1 FROM roomies.users u WHERE lower(u.email) = t.email AND u.id <> t.id);
    IF clash IS NOT NULL THEN
        RAISE EXCEPTION 'Estos emails ya pertenecen a otra cuenta: %', clash;
    END IF;

INSERT INTO auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change
)
SELECT '00000000-0000-0000-0000-000000000000', t.id, 'authenticated', 'authenticated', t.email,
       extensions.crypt('Roomies123!', extensions.gen_salt('bf')), now(),
       '{"provider":"email","providers":["email"]}'::jsonb,
       jsonb_build_object('app', 'roomies', 'name', t.name),
       now(), now(), '', '', '', ''
FROM seed_t t
WHERE NOT EXISTS (SELECT 1 FROM auth.users a WHERE a.id = t.id);

INSERT INTO auth.identities (id, provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
SELECT extensions.uuid_generate_v5(extensions.uuid_ns_url(), 'roomies-seed:identity:' || t.email),
       t.id::text, t.id,
       jsonb_build_object('sub', t.id::text, 'email', t.email, 'email_verified', true, 'phone_verified', false),
       'email', now(), now(), now()
FROM seed_t t
ON CONFLICT DO NOTHING;

-- El trigger de alta puede haber creado ya la fila; si no existe, se crea aqui.
INSERT INTO roomies.users (id, email, name)
SELECT id, email, name FROM seed_t
ON CONFLICT DO NOTHING;

-- Solo completa perfiles recien creados (no pisa cambios hechos desde la app).
UPDATE roomies.users u
SET role = 'TENANT', nickname = t.nickname, phone = t.phone, verified = true,
    contact_visible = (right(t.phone, 1)::int % 2 = 0)
FROM seed_t t
WHERE u.id = t.id AND u.nickname IS NULL AND u.phone IS NULL;

DELETE FROM roomies.emergency_contacts c
USING seed_t t
WHERE c.user_id = t.id AND c.name = '' AND c.relation = '' AND c.phone = '';

INSERT INTO roomies.emergency_contacts (id, user_id, name, relation, phone)
SELECT extensions.uuid_generate_v5(extensions.uuid_ns_url(), 'roomies-seed:contact:' || t.email || ':' || c.n),
       t.id, c.name, c.relation, c.phone
FROM seed_t t
CROSS JOIN LATERAL (VALUES (1, t.c1_name, t.c1_relation, t.c1_phone),
                           (2, t.c2_name, t.c2_relation, t.c2_phone)) AS c(n, name, relation, phone)
ON CONFLICT DO NOTHING;

END $seed$;

SELECT role, count(*) AS usuarios FROM roomies.users GROUP BY role ORDER BY role;
