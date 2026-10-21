-- ============================================================================
-- Migracion 15: el psicologo puede leer el nombre de sus pacientes
--
-- PROBLEMA
--
-- El portal del psicologo pide el nombre del paciente con un join de dos
-- saltos: `cita -> paciente -> usuario`. Las politicas de la migracion 1
-- (`paciente_select_own` y `usuario_select_own`) solo dejan leer la fila
-- propia, asi que los dos embeds venian nulos y la agenda mostraba
-- "Paciente" en vez del nombre.
--
-- SOLUCION
--
-- `public.atiende_a(id_paciente)` ya existe (migracion 2) y responde
-- exactamente "el psicologo actual tiene una cita con este paciente". Es
-- SECURITY DEFINER, asi que no hay recursion: la politica no consulta
-- `usuario` ni `paciente`, llama a una funcion que lee `cita` saltandose la
-- RLS.
--
-- La politica deja ver al psicologo solo a sus pacientes, y al administrador
-- a todos, que es lo mismo que ya hacia `cita_select`.
--
-- OJO: la RLS es por fila, no por columna. Al leer la fila de `usuario` el
-- psicologo ve tambien su correo y su `auth_id`. Para lectura de columnas
-- haria falta una vista o un RPC.
-- ============================================================================

DROP POLICY IF EXISTS paciente_select_mis_pacientes ON public.paciente;

CREATE POLICY paciente_select_mis_pacientes ON public.paciente
  FOR SELECT TO authenticated
  USING (
    (SELECT public.atiende_a(id_paciente))
    OR (SELECT public.es_administrador())
  );

COMMENT ON POLICY paciente_select_mis_pacientes ON public.paciente IS
  'El psicologo lee la ficha de los pacientes con los que tiene cita. El '
  'administrador, todas.';

DROP POLICY IF EXISTS usuario_select_mis_pacientes ON public.usuario;

CREATE POLICY usuario_select_mis_pacientes ON public.usuario
  FOR SELECT TO authenticated
  USING (
    (SELECT public.atiende_a(id_usuario))
    OR (SELECT public.es_administrador())
  );

COMMENT ON POLICY usuario_select_mis_pacientes ON public.usuario IS
  'El psicologo lee el nombre y el correo de sus pacientes. Sin esta politica '
  'el join cita -> paciente -> usuario devuelve null y la agenda muestra '
  '"Paciente".';
