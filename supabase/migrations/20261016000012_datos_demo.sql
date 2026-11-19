-- Migracion 12: datos de ejemplo para desarrollo.
--
-- Que estaba mal: la base no tenia ni una fila de negocio. La app del
-- psicologo muestra "Yani Casiani", "Karen Lucia Zapata Castano", "Jaider
-- Mercado" y "Oscar Flerez" como literales dentro del codigo Dart. Ninguno de
-- esos datos viene de la base. Sin esta siembra, conectar la app a Supabase
-- muestra pantallas vacias y no demuestra que la capa de datos funcione.
--
-- ESTOS DATOS SON FICTICIOS. No contienen informacion clinica real ni datos
-- personales de nadie. Los emails usan el dominio `.demo`, que no existe, para
-- que nunca se confundan con la persona real que esta registrada en la base.
--
-- La persona real registrada se llama "Oscar" (id_usuario 1, sin apellido) y
-- NO se toca. Ojo: la app muestra "Oscar Flerez", que es OTRO nombre. Van a
-- coexistir dos entradas parecidas. Ver la nota al final.
--
-- Idempotencia: se puede correr mas de una vez. Borra primero lo que creo
-- (identificado por el dominio `.demo`) y luego reinserta.

-- ---------------------------------------------------------------------------
-- 0. Limpieza de una siembra anterior
--
-- OJO: `paciente` no tiene columna `id_usuario`, tiene `id_paciente` que es
-- FK a usuario.id_usuario. Por eso el JOIN es explicito y no `USING`.
-- ---------------------------------------------------------------------------
DELETE FROM public.alerta WHERE id_paciente IN (
  SELECT p.id_paciente FROM public.paciente p
  JOIN public.usuario u ON u.id_usuario = p.id_paciente
  WHERE u.email LIKE '%.demo');
DELETE FROM public.evaluacion_paciente WHERE id_paciente IN (
  SELECT p.id_paciente FROM public.paciente p
  JOIN public.usuario u ON u.id_usuario = p.id_paciente
  WHERE u.email LIKE '%.demo');
DELETE FROM public.seguimiento_diario WHERE id_paciente IN (
  SELECT p.id_paciente FROM public.paciente p
  JOIN public.usuario u ON u.id_usuario = p.id_paciente
  WHERE u.email LIKE '%.demo');
DELETE FROM public.cita WHERE id_paciente IN (
  SELECT p.id_paciente FROM public.paciente p
  JOIN public.usuario u ON u.id_usuario = p.id_paciente
  WHERE u.email LIKE '%.demo');
DELETE FROM public.tarea_recomendada WHERE id_paciente IN (
  SELECT p.id_paciente FROM public.paciente p
  JOIN public.usuario u ON u.id_usuario = p.id_paciente
  WHERE u.email LIKE '%.demo');
DELETE FROM public.permiso WHERE id_sujeto IN (
  SELECT u.id_usuario FROM public.usuario u WHERE u.email LIKE '%.demo');
DELETE FROM public.disponibilidad WHERE id_psicologo IN (
  SELECT u.id_usuario FROM public.usuario u WHERE u.email LIKE '%.demo');
DELETE FROM public.empresa_usuario WHERE id_usuario IN (
  SELECT u.id_usuario FROM public.usuario u WHERE u.email LIKE '%.demo');
DELETE FROM public.psicologo WHERE id_psicologo IN (
  SELECT u.id_usuario FROM public.usuario u WHERE u.email LIKE '%.demo');
DELETE FROM public.paciente WHERE id_paciente IN (
  SELECT u.id_usuario FROM public.usuario u WHERE u.email LIKE '%.demo');
DELETE FROM public.usuario WHERE email LIKE '%.demo';
DELETE FROM public.empresa WHERE codigo = 'DEMO-MINDJORA';

-- ---------------------------------------------------------------------------
-- 1. Empresa
-- ---------------------------------------------------------------------------
INSERT INTO public.empresa (nombre, descripcion, codigo, cantidad, fecha_registro)
VALUES ('Consultorio Demo Mindjora',
        'Empresa ficticia para desarrollo. No usar en produccion.',
        'DEMO-MINDJORA', 1, now());

-- ---------------------------------------------------------------------------
-- 2. Personas
--
-- Estos usuarios NO tienen auth_id: no pueden iniciar sesion. Crear cuentas
-- reales de Supabase Auth exige la clave de servicio del proyecto, que no
-- esta disponible en este entorno. Sirven para que la app lea datos
-- completos; para iniciar sesion habria que crearlas desde el dashboard o con
-- la clave de servicio.
-- ---------------------------------------------------------------------------
INSERT INTO public.usuario (nombre, email, rol, fecha_registro) VALUES
  ('Yani Casiani',                              'yani.casiani@mindjora.demo',    'PSICOLOGO', now()),
  ('Karen Lucia Zapata Castano',               'karen.zapata@mindjora.demo',    'PACIENTE', now()),
  ('Jaider Mercado',                            'jaider.mercado@mindjora.demo',  'PACIENTE', now()),
  ('Oscar Flerez',                              'oscar.flerez@mindjora.demo',    'PACIENTE', now());

-- ---------------------------------------------------------------------------
-- 3. Roles de negocio (psicologo.id_psicologo y paciente.id_paciente son
--    claves foraneas a usuario.id_usuario, no son columnas libres)
--
-- OJO: el constraint `chk_psicologo_empresa` exige que un psicologo sea
-- independiente SIN empresa, o vinculado CON empresa. Nunca ambas. Yani
-- practica de forma independiente, asi que id_empresa va NULL.
-- ---------------------------------------------------------------------------
INSERT INTO public.psicologo (id_psicologo, tarifa_base, es_independiente, id_empresa)
SELECT u.id_usuario, 180000, true, NULL
FROM public.usuario u
WHERE u.email = 'yani.casiani@mindjora.demo';

INSERT INTO public.paciente (id_paciente, requiere_acompanante, id_empresa)
SELECT u.id_usuario, false, e.id_empresa
FROM public.usuario u, public.empresa e
WHERE u.email IN ('karen.zapata@mindjora.demo','jaider.mercado@mindjora.demo','oscar.flerez@mindjora.demo')
  AND e.codigo = 'DEMO-MINDJORA';

-- ---------------------------------------------------------------------------
-- 4. Membresia en la empresa
--
-- OJO: `rol_en_empresa` NO es el rol clinico. Solo admite ADMINISTRADOR,
-- GESTOR u OBSERVADOR (constraint empresa_usuario_rol). Es la posicion
-- dentro de la empresa, no si es psicologo o paciente, que eso vive en
-- `usuario.rol`. Yani administra el consultorio; los tres pacientes solo
-- observan su propia ficha.
-- ---------------------------------------------------------------------------
INSERT INTO public.empresa_usuario (id_empresa, id_usuario, rol_en_empresa, estado)
SELECT e.id_empresa, u.id_usuario,
       CASE WHEN u.rol = 'PSICOLOGO' THEN 'ADMINISTRADOR' ELSE 'OBSERVADOR' END,
       'ACTIVO'
FROM public.usuario u, public.empresa e
WHERE u.email LIKE '%.demo' AND e.codigo = 'DEMO-MINDJORA';

-- ---------------------------------------------------------------------------
-- 5. Permisos clinicos de la psicologa
--
-- OJO: el filtro de `demo_pac` es obligatorio. Un `CROSS JOIN public.paciente`
-- sin filtro incluiria tambien a la persona real registrada, y le otorgaria a
-- una psicologa de demostracion acceso a sus datos clinicos.
--
-- NOTA: el constraint empresa_no_alcanza_clinico impide que un sujeto de rol
-- EMPRESA alcanza recursos clinicos. Aqui el sujeto es PSICOLOGO, asi que
-- pasa. Esto es lo que se verifico en la migracion 3.
-- ---------------------------------------------------------------------------
INSERT INTO public.permiso (rol_sujeto, id_sujeto, tipo_recurso, id_recurso, nivel, ambito, otorgado_por, estado)
SELECT 'PSICOLOGO', psy.id_psicologo, r.tipo_recurso, demo_pac.id_paciente, 'ESCRITURA', 'PROPIO', psy.id_psicologo, 'ACTIVO'
FROM public.psicologo psy
CROSS JOIN (VALUES ('NOTA_CLINICA'::tipo_recurso),('SEGUIMIENTO'),('TAREA'),('TEST_RESULTADO'),('FICHA_PACIENTE'),('ALERTA')) AS r(tipo_recurso)
JOIN public.paciente demo_pac ON demo_pac.id_paciente IN (
        SELECT p.id_paciente
        FROM public.paciente p
        JOIN public.usuario pu ON pu.id_usuario = p.id_paciente
        WHERE pu.email LIKE '%.demo')
WHERE psy.id_psicologo = (SELECT id_usuario FROM public.usuario WHERE email='yani.casiani@mindjora.demo');

-- ---------------------------------------------------------------------------
-- 6. Disponibilidad de la psicologa
--
-- Horarios de HOY y de MANANA. La de hoy a las 18:00 se marca NO_DISPONIBLE a
-- proposito, para que se vea un horario tomado junto a los disponibles.
--
-- OJO: el estado valido es DISPONIBLE o NO_DISPONIBLE. No existe "OCUPADA".
-- ---------------------------------------------------------------------------
INSERT INTO public.disponibilidad (id_psicologo, fecha_hora_inicio, fecha_hora_fin, estado)
SELECT psy.id_psicologo, h.inicio, h.inicio + interval '1 hour', h.estado
FROM public.psicologo psy
CROSS JOIN (VALUES
  (date_trunc('day', now()) + interval '18 hours', 'NO_DISPONIBLE'::varchar),
  (date_trunc('day', now()) + interval '19 hours', 'DISPONIBLE'::varchar),
  (date_trunc('day', now()) + interval '20 hours', 'DISPONIBLE'::varchar),
  (date_trunc('day', now()) + interval '1 day' + interval '9 hours', 'DISPONIBLE'::varchar),
  (date_trunc('day', now()) + interval '1 day' + interval '10 hours', 'DISPONIBLE'::varchar),
  (date_trunc('day', now()) + interval '1 day' + interval '11 hours', 'DISPONIBLE'::varchar)
) AS h(inicio, estado)
WHERE psy.id_psicologo = (SELECT id_usuario FROM public.usuario WHERE email='yani.casiani@mindjora.demo');

-- ---------------------------------------------------------------------------
-- 7. Citas
--
-- INSERT directo, no `reservar_slot`: esa funcion exige sesion autenticada y
-- solo deja reservar sobre la propia cuenta, que es lo correcto en produccion
-- pero no se puede usar para sembrar datos de varias personas a la vez.
--
-- Se respeta el indice unico parcial (id_psicologo, fecha_hora) con estado
-- PENDIENTE o CONFIRMADA: no hay dos citas activas en el mismo horario.
--
-- OJO: el estado valido es COMPLETADA, no REALIZADA. La app muestra
-- "Realizada"; la columna se llama COMPLETADA. El mapeo va en la capa Dart.
-- ---------------------------------------------------------------------------
INSERT INTO public.cita (id_paciente, id_psicologo, fecha_hora, estado_cita, modalidad, motivo_consulta)
SELECT pac.id_paciente, psy.id_psicologo,
       CASE c.etiqueta
         WHEN 'Ahora'        THEN now()
         WHEN 'Hace 2 horas' THEN now() - interval '2 hours'
         WHEN 'Esta tarde'   THEN date_trunc('day', now()) + interval '19 hours'
         WHEN 'Manana 09:00' THEN date_trunc('day', now()) + interval '1 day' + interval '9 hours'
       END,
       c.estado, c.modalidad, c.motivo
FROM (VALUES
  ('jaider.mercado@mindjora.demo', 'Ahora',        'CONFIRMADA'::varchar, 'TELECONSULTA'::tipo_modalidad, 'Primera Sesion Evaluacion'),
  ('karen.zapata@mindjora.demo',   'Hace 2 horas', 'COMPLETADA'::varchar, 'PRESENCIAL'::tipo_modalidad,   'Terapia Individual TCC'),
  ('oscar.flerez@mindjora.demo',   'Esta tarde',   'CONFIRMADA'::varchar, 'PRESENCIAL'::tipo_modalidad,   'Seguimiento Ansiedad Social'),
  ('karen.zapata@mindjora.demo',   'Manana 09:00', 'PENDIENTE'::varchar,   'TELECONSULTA'::tipo_modalidad, 'Terapia Individual TCC')
) AS c(email, etiqueta, estado, modalidad, motivo)
JOIN public.usuario u ON u.email = c.email
JOIN public.paciente pac ON pac.id_paciente = u.id_usuario
JOIN public.psicologo psy ON psy.id_psicologo = (SELECT id_usuario FROM public.usuario WHERE email='yani.casiani@mindjora.demo');

-- ---------------------------------------------------------------------------
-- 8. Tareas recomendadas
-- ---------------------------------------------------------------------------
INSERT INTO public.tarea_recomendada (id_paciente, id_psicologo, descripcion, fecha_asignacion, completada)
SELECT pac.id_paciente, psy.id_psicologo, t.descripcion, now() - (t.dias || ' days')::interval, t.completada
FROM (VALUES
  ('jaider.mercado@mindjora.demo', 'Completar ficha de admision',        1, false),
  ('jaider.mercado@mindjora.demo', 'Enviar consentimiento informado',   0, false),
  ('karen.zapata@mindjora.demo',   'Registro de animo de la sesion',     0, true),
  ('karen.zapata@mindjora.demo',   'Tarea semanal de seguimiento',      0, false),
  ('oscar.flerez@mindjora.demo',   'Revisar escala de ansiedad',        2, false)
) AS t(email, descripcion, dias, completada)
JOIN public.usuario u ON u.email = t.email
JOIN public.paciente pac ON pac.id_paciente = u.id_usuario
JOIN public.psicologo psy ON psy.id_psicologo = (SELECT id_usuario FROM public.usuario WHERE email='yani.casiani@mindjora.demo');

-- ---------------------------------------------------------------------------
-- 9. Tests psicometricos y sus resultados
-- ---------------------------------------------------------------------------
INSERT INTO public.test_psicometrico (nombre, descripcion) VALUES
  ('Escala de ansiedad de Hamilton', 'Ansiedad clinica. Rango util 0 a 52.'),
  ('Inventario de depresion de Beck', 'Depresion. Rango util 0 a 63.'),
  ('Escala de calidad de sueno de Pittsburgh', 'Sueno. Rango util 0 a 21.');

INSERT INTO public.evaluacion_paciente (id_cita, id_paciente, id_test, puntaje_total, completado, fecha_completado)
SELECT c.id_cita, c.id_paciente, t.id_test, e.puntaje, true, now() - interval '1 day'
FROM (VALUES
  ('karen.zapata@mindjora.demo',   'Escala de ansiedad de Hamilton',        11),
  ('karen.zapata@mindjora.demo',   'Inventario de depresion de Beck',        8),
  ('oscar.flerez@mindjora.demo',   'Escala de calidad de sueno de Pittsburgh', 5)
) AS e(email, test, puntaje)
JOIN public.usuario u ON u.email = e.email
JOIN public.paciente pac ON pac.id_paciente = u.id_usuario
JOIN public.test_psicometrico t ON t.nombre = e.test
LEFT JOIN LATERAL (
  SELECT id_cita FROM public.cita
  WHERE id_paciente = pac.id_paciente AND estado_cita = 'COMPLETADA'
  ORDER BY fecha_hora DESC LIMIT 1
) c ON true;

-- ---------------------------------------------------------------------------
-- 10. Seguimiento diario (alimenta el motor de alertas RF13)
--
-- Karen: 7 dias en torno a 70 y un dia en 35. La media de los 7 previos es
-- ~67, y 35 <= 67 * 0.60, asi que dispara CAIDA_SOSTENIDA de severidad MEDIA.
--
-- Jaider: tres dias seguidos por debajo de 20. Dispara
-- ANIMO_BAJO_CONSECUTIVO de severidad ALTA. Esta alerta la genera el trigger
-- `evaluar_deterioro`, no esta insertada a mano.
--
-- Oscar Flerez: estable. No genera ninguna alerta. Sirve para comprobar que el
-- motor no dispara de mas.
--
-- Las fechas van hacia atras respecto de hoy, no hacia adelante, para que el
-- trigger calcule la ventana de 7 dias sobre datos ya existentes.
-- ---------------------------------------------------------------------------
INSERT INTO public.seguimiento_diario (id_paciente, nivel_animo, es_critico, comentarios, fecha_registro, fecha)
SELECT pac.id_paciente, s.nivel, false, s.comentario, s.fecha::timestamptz, s.fecha
FROM (VALUES
  -- Karen: declineo lento y caida final
  ('karen.zapata@mindjora.demo',  70, (current_date - 7)::date, 'Semana tranquila'),
  ('karen.zapata@mindjora.demo',  68, (current_date - 6)::date, 'Mejorando el sueno'),
  ('karen.zapata@mindjora.demo',  72, (current_date - 5)::date, 'Buen dia'),
  ('karen.zapata@mindjora.demo',  66, (current_date - 4)::date, 'Algo de ansiedad'),
  ('karen.zapata@mindjora.demo',  70, (current_date - 3)::date, 'Sesion productive'),
  ('karen.zapata@mindjora.demo',  65, (current_date - 2)::date, 'Dia largo'),
  ('karen.zapata@mindjora.demo',  64, (current_date - 1)::date, 'Algo decansada'),
  ('karen.zapata@mindjora.demo',  35, current_date,             'Mal dia'),
  -- Jaider: tres dias bajo el umbral de 20
  ('jaider.mercado@mindjora.demo', 15, (current_date - 2)::date, 'Sin energia'),
  ('jaider.mercado@mindjora.demo', 18, (current_date - 1)::date, 'Dificil despertar'),
  ('jaider.mercado@mindjora.demo', 12, current_date,             'Muy bajo'),
  -- Oscar Flerez: estable, sin alertas
  ('oscar.flerez@mindjora.demo',   72, (current_date - 7)::date, 'Estable'),
  ('oscar.flerez@mindjora.demo',   74, (current_date - 6)::date, 'Estable'),
  ('oscar.flerez@mindjora.demo',   70, (current_date - 5)::date, 'Estable'),
  ('oscar.flerez@mindjora.demo',   73, (current_date - 4)::date, 'Estable'),
  ('oscar.flerez@mindjora.demo',   71, (current_date - 3)::date, 'Estable'),
  ('oscar.flerez@mindjora.demo',   69, (current_date - 2)::date, 'Estable'),
  ('oscar.flerez@mindjora.demo',   72, (current_date - 1)::date, 'Estable')
) AS s(email, nivel, fecha, comentario)
JOIN public.usuario u ON u.email = s.email
JOIN public.paciente pac ON pac.id_paciente = u.id_usuario;

-- ---------------------------------------------------------------------------
-- NOTA sobre "Oscar"
-- ---------------------------------------------------------------------------
-- En la base hay una persona real registrada como "Oscar" (id_usuario 1), sin
-- apellido. La app muestra "Oscar Flerez". Son dos entradas distintas y van a
-- aparecer lado a lado en cualquier listado. Esta siembra NO modifica a la
-- persona real. Si en realidad es la misma persona, hay que unificar los
-- registros; si son dos personas distintas, hay que cambiar el nombre que
-- muestra la app.