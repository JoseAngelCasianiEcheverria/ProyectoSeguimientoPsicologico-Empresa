-- Migracion 1: invariantes reales de RLS.
--
-- Contexto: las 14 tablas tienen RLS activo pero 34 de sus 37 politicas eran
-- `FOR public USING (true)`. Varias politicas PERMISSIVE se combinan con OR,
-- asi que el efecto real era: cualquier usuario autenticado podia leer y
-- escribir todas las tablas. Entre ellas `diagnostico`.
--
-- Eso viola la invariante central del taller (CU04 escenario 5a): la Empresa
-- nunca debe alcanzar notas clinicas, diagnostico ni prediagnostico.
--
-- Decisiones que aqui se toman:
--
-- 1. El rol se resuelve con `usuario.auth_id -> auth.users.id`, que es el
--    enlace que ya existe en el esquema. No se agrega el rol a los claims.
-- 2. Las funciones van como SECURITY DEFINER con `search_path` vacio. Sin eso,
--    consultar `usuario` desde una politica sobre `usuario` entra en recursion
--    infinita.
-- 3. `empresa` y `permiso` NO reciben politica en esta migracion. No hay forma
--    de saber a que empresa pertenece un usuario: `usuario` no tiene `id_empresa`
--    y `empresa_usuario` no existe. Sin ese enlace, cualquier politica seria
--    inventada. Se quedan sin politica, que en RLS significa denegado.
--    `acompanante` por lo mismo: no tiene FK a `usuario` todavia.

-- ---------------------------------------------------------------------------
-- Funciones de contexto
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.mi_usuario_id()
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT u.id_usuario
  FROM public.usuario u
  WHERE u.auth_id = (SELECT auth.uid())
  LIMIT 1
$$;

CREATE OR REPLACE FUNCTION public.mi_rol()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT u.rol
  FROM public.usuario u
  WHERE u.auth_id = (SELECT auth.uid())
  LIMIT 1
$$;

CREATE OR REPLACE FUNCTION public.es_administrador()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT coalesce((SELECT public.mi_rol() = 'ADMINISTRADOR'), false)
$$;

CREATE OR REPLACE FUNCTION public.es_psicologo()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT coalesce((SELECT public.mi_rol() = 'PSICOLOGO'), false)
$$;

CREATE OR REPLACE FUNCTION public.es_paciente()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT coalesce((SELECT public.mi_rol() = 'PACIENTE'), false)
$$;

-- Identificador del psicologo del usuario actual, si lo es.
CREATE OR REPLACE FUNCTION public.mi_psicologo_id()
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT p.id_psicologo
  FROM public.psicologo p
  WHERE p.id_psicologo = (SELECT public.mi_usuario_id())
  LIMIT 1
$$;

-- El usuario actual tiene al menos este paciente entre sus acompanantes.
-- Hoy siempre es falso: `acompanante` no tiene FK a `usuario`. Se deja la
-- funcion place para que la politica exista y empiece a proteger en cuanto se
-- agregue el enlace.
CREATE OR REPLACE FUNCTION public.acompana_a(_id_paciente integer)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT false
$$;

-- ---------------------------------------------------------------------------
-- Limpieza: se retiran las politicas abiertas
-- ---------------------------------------------------------------------------

DROP POLICY IF EXISTS acompanante_delete ON public.acompanante;
DROP POLICY IF EXISTS acompanante_insert ON public.acompanante;
DROP POLICY IF EXISTS acompanante_select ON public.acompanante;
DROP POLICY IF EXISTS alerta_insert ON public.alerta;
DROP POLICY IF EXISTS alerta_select ON public.alerta;
DROP POLICY IF EXISTS alerta_update ON public.alerta;
DROP POLICY IF EXISTS cita_insert ON public.cita;
DROP POLICY IF EXISTS cita_select ON public.cita;
DROP POLICY IF EXISTS cita_update ON public.cita;
DROP POLICY IF EXISTS diagnostico_insert ON public.diagnostico;
DROP POLICY IF EXISTS diagnostico_select ON public.diagnostico;
DROP POLICY IF EXISTS diagnostico_update ON public.diagnostico;
DROP POLICY IF EXISTS disponibilidad_insert ON public.disponibilidad;
DROP POLICY IF EXISTS disponibilidad_select ON public.disponibilidad;
DROP POLICY IF EXISTS disponibilidad_update ON public.disponibilidad;
DROP POLICY IF EXISTS empresa_insert ON public.empresa;
DROP POLICY IF EXISTS empresa_select ON public.empresa;
DROP POLICY IF EXISTS evaluacion_insert ON public.evaluacion_paciente;
DROP POLICY IF EXISTS evaluacion_select ON public.evaluacion_paciente;
DROP POLICY IF EXISTS evaluacion_update ON public.evaluacion_paciente;
DROP POLICY IF EXISTS paciente_insert ON public.paciente;
DROP POLICY IF EXISTS paciente_select ON public.paciente;
DROP POLICY IF EXISTS pago_insert ON public.pago;
DROP POLICY IF EXISTS pago_select ON public.pago;
DROP POLICY IF EXISTS pago_update ON public.pago;
DROP POLICY IF EXISTS permiso_insert ON public.permiso;
DROP POLICY IF EXISTS permiso_select ON public.permiso;
DROP POLICY IF EXISTS psicologo_insert ON public.psicologo;
DROP POLICY IF EXISTS psicologo_select ON public.psicologo;
DROP POLICY IF EXISTS seguimiento_insert ON public.seguimiento_diario;
DROP POLICY IF EXISTS seguimiento_select ON public.seguimiento_diario;
DROP POLICY IF EXISTS tarea_insert ON public.tarea_recomendada;
DROP POLICY IF EXISTS tarea_select ON public.tarea_recomendada;
DROP POLICY IF EXISTS tarea_update ON public.tarea_recomendada;
DROP POLICY IF EXISTS test_insert ON public.test_psicometrico;
DROP POLICY IF EXISTS test_select ON public.test_psicometrico;
DROP POLICY IF EXISTS usuario_insert ON public.usuario;
DROP POLICY IF EXISTS usuario_select_own ON public.usuario;
DROP POLICY IF EXISTS usuario_update_own ON public.usuario;

-- ---------------------------------------------------------------------------
-- usuario: cada quien ve y edita solo su fila. El administrador ve todas.
-- ---------------------------------------------------------------------------

CREATE POLICY usuario_select_own ON public.usuario
  FOR SELECT TO authenticated
  USING (id_usuario = (SELECT public.mi_usuario_id()) OR (SELECT public.es_administrador()));

CREATE POLICY usuario_update_own ON public.usuario
  FOR UPDATE TO authenticated
  USING (id_usuario = (SELECT public.mi_usuario_id()) OR (SELECT public.es_administrador()))
  WITH CHECK (id_usuario = (SELECT public.mi_usuario_id()) OR (SELECT public.es_administrador()));

-- El alta de cuenta la hace el servidor al confirmar el registro, no el cliente.

-- ---------------------------------------------------------------------------
-- psicologo: su propia ficha, y cualquiera puede ver el catalogo (RF05).
-- ---------------------------------------------------------------------------

CREATE POLICY psicologo_select ON public.psicologo
  FOR SELECT TO authenticated
  USING (true);

CREATE POLICY psicologo_update_own ON public.psicologo
  FOR UPDATE TO authenticated
  USING (id_psicologo = (SELECT public.mi_psicologo_id()) OR (SELECT public.es_administrador()))
  WITH CHECK (id_psicologo = (SELECT public.mi_psicologo_id()) OR (SELECT public.es_administrador()));

-- ---------------------------------------------------------------------------
-- paciente: solo su propia ficha. La Empresa no entra por aqui.
-- ---------------------------------------------------------------------------

CREATE POLICY paciente_select_own ON public.paciente
  FOR SELECT TO authenticated
  USING (id_paciente = (SELECT public.mi_usuario_id()) OR (SELECT public.es_administrador()));

-- ---------------------------------------------------------------------------
-- cita: el paciente ve las suyas, el psicologo las suyas. Nadie mas.
-- ---------------------------------------------------------------------------

CREATE POLICY cita_select ON public.cita
  FOR SELECT TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR id_psicologo = (SELECT public.mi_psicologo_id())
    OR (SELECT public.es_administrador())
  );

CREATE POLICY cita_update ON public.cita
  FOR UPDATE TO authenticated
  USING (
    id_psicologo = (SELECT public.mi_psicologo_id())
    OR (SELECT public.es_administrador())
  )
  WITH CHECK (
    id_psicologo = (SELECT public.mi_psicologo_id())
    OR (SELECT public.es_administrador())
  );

-- ---------------------------------------------------------------------------
-- disponibilidad: publica para poder reservar (RF05).
-- ---------------------------------------------------------------------------

CREATE POLICY disponibilidad_select ON public.disponibilidad
  FOR SELECT TO authenticated
  USING (true);

CREATE POLICY disponibilidad_update ON public.disponibilidad
  FOR UPDATE TO authenticated
  USING (id_psicologo = (SELECT public.mi_psicologo_id()) OR (SELECT public.es_administrador()))
  WITH CHECK (id_psicologo = (SELECT public.mi_psicologo_id()) OR (SELECT public.es_administrador()));

-- ---------------------------------------------------------------------------
-- diagnostico: SOLO el psicologo que atendio la cita y el administrador.
-- Esta es la invariante central. La Empresa queda fuera por construccion.
-- ---------------------------------------------------------------------------

CREATE POLICY diagnostico_select ON public.diagnostico
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_cita = diagnostico.id_cita
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
    OR (SELECT public.es_administrador())
  );

CREATE POLICY diagnostico_insert ON public.diagnostico
  FOR INSERT TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_cita = diagnostico.id_cita
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
    OR (SELECT public.es_administrador())
  );

CREATE POLICY diagnostico_update ON public.diagnostico
  FOR UPDATE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_cita = diagnostico.id_cita
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
    OR (SELECT public.es_administrador())
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_cita = diagnostico.id_cita
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
    OR (SELECT public.es_administrador())
  );

-- ---------------------------------------------------------------------------
-- seguimiento_diario: el paciente escribe el suyo, el psicologo lo lee si el
-- paciente es suyo.
-- ---------------------------------------------------------------------------

CREATE POLICY seguimiento_select ON public.seguimiento_diario
  FOR SELECT TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT public.es_administrador())
    OR EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_paciente = seguimiento_diario.id_paciente
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
  );

CREATE POLICY seguimiento_insert ON public.seguimiento_diario
  FOR INSERT TO authenticated
  WITH CHECK (id_paciente = (SELECT public.mi_usuario_id()));

-- ---------------------------------------------------------------------------
-- alerta: solo al psicologo asignado.
-- ---------------------------------------------------------------------------

CREATE POLICY alerta_select ON public.alerta
  FOR SELECT TO authenticated
  USING (id_psicologo = (SELECT public.mi_psicologo_id()) OR (SELECT public.es_administrador()));

CREATE POLICY alerta_update ON public.alerta
  FOR UPDATE TO authenticated
  USING (id_psicologo = (SELECT public.mi_psicologo_id()) OR (SELECT public.es_administrador()))
  WITH CHECK (id_psicologo = (SELECT public.mi_psicologo_id()) OR (SELECT public.es_administrador()));

-- ---------------------------------------------------------------------------
-- tarea_recomendada: paciente y psicologo asignado.
-- ---------------------------------------------------------------------------

CREATE POLICY tarea_select ON public.tarea_recomendada
  FOR SELECT TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR id_psicologo = (SELECT public.mi_psicologo_id())
    OR (SELECT public.es_administrador())
  );

CREATE POLICY tarea_update ON public.tarea_recomendada
  FOR UPDATE TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR id_psicologo = (SELECT public.mi_psicologo_id())
    OR (SELECT public.es_administrador())
  )
  WITH CHECK (
    id_paciente = (SELECT public.mi_usuario_id())
    OR id_psicologo = (SELECT public.mi_psicologo_id())
    OR (SELECT public.es_administrador())
  );

-- ---------------------------------------------------------------------------
-- pago: no tiene id_paciente ni id_psicologo, solo id_cita. Hay que pasar por
-- la cita para saber de whom es el pago.
-- ---------------------------------------------------------------------------

CREATE POLICY pago_select ON public.pago
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_cita = pago.id_cita
        AND (
          c.id_paciente = (SELECT public.mi_usuario_id())
          OR c.id_psicologo = (SELECT public.mi_psicologo_id())
        )
    )
    OR (SELECT public.es_administrador())
  );

CREATE POLICY pago_update ON public.pago
  FOR UPDATE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_cita = pago.id_cita
        AND (
          c.id_paciente = (SELECT public.mi_usuario_id())
          OR c.id_psicologo = (SELECT public.mi_psicologo_id())
        )
    )
    OR (SELECT public.es_administrador())
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_cita = pago.id_cita
        AND (
          c.id_paciente = (SELECT public.mi_usuario_id())
          OR c.id_psicologo = (SELECT public.mi_psicologo_id())
        )
    )
    OR (SELECT public.es_administrador())
  );

-- ---------------------------------------------------------------------------
-- test_psicometrico: catalogo de solo lectura.
-- ---------------------------------------------------------------------------

CREATE POLICY test_select ON public.test_psicometrico
  FOR SELECT TO authenticated
  USING (true);

-- ---------------------------------------------------------------------------
-- evaluacion_paciente: el paciente y el psicologo que lo atiende.
-- ---------------------------------------------------------------------------

CREATE POLICY evaluacion_select ON public.evaluacion_paciente
  FOR SELECT TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT public.es_administrador())
    OR EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_paciente = evaluacion_paciente.id_paciente
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
  );

CREATE POLICY evaluacion_insert ON public.evaluacion_paciente
  FOR INSERT TO authenticated
  WITH CHECK (id_paciente = (SELECT public.mi_usuario_id()));

CREATE POLICY evaluacion_update ON public.evaluacion_paciente
  FOR UPDATE TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT public.es_administrador())
    OR EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_paciente = evaluacion_paciente.id_paciente
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
  )
  WITH CHECK (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT public.es_administrador())
    OR EXISTS (
      SELECT 1 FROM public.cita c
      WHERE c.id_paciente = evaluacion_paciente.id_paciente
        AND c.id_psicologo = (SELECT public.mi_psicologo_id())
    )
  );

-- ---------------------------------------------------------------------------
-- acompanante: el paciente ve los suyos. El acompanante todavia no puede
-- autenticarse de forma resoluble, asi que su acceso queda denegado.
-- ---------------------------------------------------------------------------

CREATE POLICY acompanante_select ON public.acompanante
  FOR SELECT TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT (SELECT public.acompana_a(id_paciente)))
    OR (SELECT public.es_administrador())
  );

CREATE POLICY acompanante_insert ON public.acompanante
  FOR INSERT TO authenticated
  WITH CHECK (id_paciente = (SELECT public.mi_usuario_id()));

CREATE POLICY acompanante_delete ON public.acompanante
  FOR DELETE TO authenticated
  USING (id_paciente = (SELECT public.mi_usuario_id()) OR (SELECT public.es_administrador()));