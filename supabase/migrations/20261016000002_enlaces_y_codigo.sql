-- Migracion 2: los enlaces que faltaban, mas B7 y B6.
--
-- Que resuelve:
--   B7  empresa.codigo, sin el cual no existe login de empresa
--   B6  paciente.id_empresa, sin el cual no se sabe que licencia cubre la sesion
--   B4  acompanante.usuario_id, sin el cual RF15 no tiene sentido
--   empresa y permiso se quedan sin politica desde la migracion 1; aqui ya
--       pueden recibirla porque por fin existe el enlace
--
-- Decisiones que aqui se toman:
--
-- 1. Tabla puente `empresa_usuario` en vez de columna `usuario.id_empresa`.
--    `psicologo` ya tiene `id_empresa` como columna directa; agregar otra en
--    `usuario` crearia dos fuentes de verdad para el mismo dato. La tabla
--    puente ademas aguanta el caso de un profesional en varias empresas.
--
-- 2. `usuario.rol` pasa de varchar libre a enum. Todo el modelo de seguridad
--    compara strings de rol; un typo como 'PSICÓLOGO' con tilde denegaria el
--    acceso en silencio. El enum lo hace imposible.
--
-- 3. Se elimina `usuario.password`. Las contrasenas viven en `auth.users`.
--    Tenerlas aqui duplica el secreto y, si queda NOT NULL, obliga a guardar
--    una.
--
-- Todas las tablas siguen en cero filas, asi que nada de esto destruye datos.

-- ---------------------------------------------------------------------------
-- Tipo de rol
-- ---------------------------------------------------------------------------

CREATE TYPE public.rol_usuario AS ENUM (
  'PACIENTE',
  'PSICOLOGO',
  'EMPRESA',
  'ACOMPANANTE',
  'ADMINISTRADOR'
);

ALTER TABLE public.usuario ALTER COLUMN rol DROP DEFAULT;
ALTER TABLE public.usuario
  ALTER COLUMN rol TYPE public.rol_usuario USING rol::public.rol_usuario;
ALTER TABLE public.usuario ALTER COLUMN rol SET DEFAULT 'PACIENTE'::public.rol_usuario;
ALTER TABLE public.usuario ALTER COLUMN rol SET NOT NULL;

-- ---------------------------------------------------------------------------
-- La contrasena no vive aqui
-- ---------------------------------------------------------------------------

ALTER TABLE public.usuario DROP COLUMN password;

-- ---------------------------------------------------------------------------
-- B7: codigo de empresa
-- ---------------------------------------------------------------------------

ALTER TABLE public.empresa
  ADD COLUMN codigo varchar(20);

-- Se rellena antes de poner la restriccion, para no dejar la tabla invalida.
UPDATE public.empresa
SET codigo = 'EMP-' || lpad(id_empresa::text, 5, '0')
WHERE codigo IS NULL;

ALTER TABLE public.empresa
  ALTER COLUMN codigo SET NOT NULL,
  ADD CONSTRAINT empresa_codigo_uk UNIQUE (codigo),
  ADD CONSTRAINT empresa_codigo_formato
    CHECK (codigo ~ '^[A-Z0-9-]{3,20}$');

COMMENT ON COLUMN public.empresa.codigo IS
  'Identificador con el que la empresa ingresa. Formatos vistos en el diseno: CL-84920194-K, ENT-042, EMP-SALUD-2025.';

-- ---------------------------------------------------------------------------
-- B6: que empresa cubre la sesion del paciente
-- ---------------------------------------------------------------------------

ALTER TABLE public.paciente
  ADD COLUMN id_empresa integer REFERENCES public.empresa(id_empresa) ON DELETE SET NULL;

-- ---------------------------------------------------------------------------
-- Puente usuario <-> empresa
-- ---------------------------------------------------------------------------

CREATE TABLE public.empresa_usuario (
  id_empresa_usuario serial PRIMARY KEY,
  id_empresa integer NOT NULL REFERENCES public.empresa(id_empresa) ON DELETE CASCADE,
  id_usuario integer NOT NULL REFERENCES public.usuario(id_usuario) ON DELETE CASCADE,
  rol_en_empresa varchar(30) NOT NULL DEFAULT 'ADMINISTRADOR',
  estado varchar(20) NOT NULL DEFAULT 'ACTIVO',
  fecha_asignacion timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_empresa_usuario UNIQUE (id_empresa, id_usuario),
  CONSTRAINT empresa_usuario_rol CHECK (
    rol_en_empresa IN ('ADMINISTRADOR', 'GESTOR', 'OBSERVADOR')
  ),
  CONSTRAINT empresa_usuario_estado CHECK (estado IN ('ACTIVO', 'SUSPENDIDO'))
);

CREATE INDEX idx_empresa_usuario_usuario ON public.empresa_usuario(id_usuario);
CREATE INDEX idx_empresa_usuario_empresa ON public.empresa_usuario(id_empresa);

ALTER TABLE public.empresa_usuario ENABLE ROW LEVEL SECURITY;

-- ---------------------------------------------------------------------------
-- B4: el acompanante puede tener cuenta
-- ---------------------------------------------------------------------------

ALTER TABLE public.acompanante
  ADD COLUMN usuario_id integer REFERENCES public.usuario(id_usuario) ON DELETE SET NULL;

CREATE UNIQUE INDEX idx_acompanante_usuario
  ON public.acompanante(usuario_id)
  WHERE usuario_id IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Funciones que ahora si pueden resolver
-- ---------------------------------------------------------------------------

-- Empresa a la que pertenece el usuario actual.
CREATE OR REPLACE FUNCTION public.mi_empresa_id()
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT eu.id_empresa
  FROM public.empresa_usuario eu
  WHERE eu.id_usuario = (SELECT public.mi_usuario_id())
    AND eu.estado = 'ACTIVO'
  ORDER BY eu.id_empresa
  LIMIT 1
$$;

CREATE OR REPLACE FUNCTION public.es_empresa()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT coalesce((SELECT public.mi_rol() = 'EMPRESA'), false)
$$;

-- El usuario actual es el acompanante registrado de este paciente.
-- Antes era un SELECT false fijo porque no habia forma de saberlo.
CREATE OR REPLACE FUNCTION public.acompana_a(_id_paciente integer)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.acompanante a
    WHERE a.id_paciente = _id_paciente
      AND a.usuario_id IS NOT NULL
      AND a.usuario_id = (SELECT public.mi_usuario_id())
  )
$$;

-- El psicologo actual atiende a este paciente.
CREATE OR REPLACE FUNCTION public.atiende_a(_id_paciente integer)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.cita c
    WHERE c.id_paciente = _id_paciente
      AND c.id_psicologo = (SELECT public.mi_psicologo_id())
  )
$$;

-- ---------------------------------------------------------------------------
-- Políticas que faltaban: empresa y empresa_usuario
-- ---------------------------------------------------------------------------

CREATE POLICY empresa_select ON public.empresa
  FOR SELECT TO authenticated
  USING (
    id_empresa = (SELECT public.mi_empresa_id())
    OR (SELECT public.es_administrador())
  );

CREATE POLICY empresa_update ON public.empresa
  FOR UPDATE TO authenticated
  USING (id_empresa = (SELECT public.mi_empresa_id()) OR (SELECT public.es_administrador()))
  WITH CHECK (id_empresa = (SELECT public.mi_empresa_id()) OR (SELECT public.es_administrador()));

-- El alta de empresa la hace el administrador de plataforma (RF01, CU01).
CREATE POLICY empresa_insert ON public.empresa
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT public.es_administrador()));

CREATE POLICY empresa_usuario_select ON public.empresa_usuario
  FOR SELECT TO authenticated
  USING (
    id_usuario = (SELECT public.mi_usuario_id())
    OR id_empresa = (SELECT public.mi_empresa_id())
    OR (SELECT public.es_administrador())
  );

-- ---------------------------------------------------------------------------
-- Se rehace la politica de acompanante: ya puede resolverse el vinculo
-- ---------------------------------------------------------------------------

DROP POLICY IF EXISTS acompanante_select ON public.acompanante;

CREATE POLICY acompanante_select ON public.acompanante
  FOR SELECT TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT public.acompana_a(id_paciente))
    OR (SELECT public.es_administrador())
  );

CREATE POLICY acompanante_update ON public.acompanante
  FOR UPDATE TO authenticated
  USING (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT public.acompana_a(id_paciente))
    OR (SELECT public.es_administrador())
  )
  WITH CHECK (
    id_paciente = (SELECT public.mi_usuario_id())
    OR (SELECT public.acompana_a(id_paciente))
    OR (SELECT public.es_administrador())
  );

-- ---------------------------------------------------------------------------
-- El paciente ahora puede saber si su acompanante tiene cuenta: el token de
-- un administrador se resuelve con el enum, no con un string suelto.
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.mi_rol()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT u.rol::text
  FROM public.usuario u
  WHERE u.auth_id = (SELECT auth.uid())
  LIMIT 1
$$;