-- Migracion 3: rediseño de la tabla permiso (B3).
--
-- Que estaba mal:
--
--   id_psicologo  NOT NULL
--   id_paciente   NOT NULL
--
-- Exigia psicologo y paciente simultaneos. Eso deja fuera toda fila de tipo
-- Empresa, toda fila de Paciente hacia Acompanante y toda fila de
-- Administrador. Solo modelaba el par psicologo-paciente. Ademas no tenia
-- `estado`, asi que un permiso no se podia revocar, que es justo lo que pide
-- RF15. Y no tenia ambito, asi que no se podia expresar "solo lo asignado".
--
-- Que se hace: se borra y se recrea con la forma por sujeto y recurso.
-- `permiso` es tabla hoja, ninguna FK la apunta, asi que el borrado es limpio.
--
-- Seguridad del borrado: la tabla original exigia `id_psicologo NOT NULL` con
-- FK a `psicologo`. A la fecha de esta migracion hay 0 filas en `psicologo`,
-- luego no podia existir ninguna fila en `permiso`. No se perdio nada.
--
-- Decision que conviene revisar: el diseno de Figma propone dos niveles,
-- OPER 1 y OPER 2. Se implementan tres: LECTURA, ESCRITURA y TOTAL. RF04 pide
-- distinguir lo que se puede VER de lo que se puede MODIFICAR, y dos niveles
-- no alcanzan para eso. Si el diseno exige dos, se ajusta despues.

-- ---------------------------------------------------------------------------
-- Tipos del dominio de permisos
-- ---------------------------------------------------------------------------

CREATE TYPE public.tipo_recurso AS ENUM (
  'NOTA_CLINICA',
  'DIAGNOSTICO',
  'PREDIAGNOSTICO',
  'TEST_RESULTADO',
  'SEGUIMIENTO',
  'TAREA',
  'ALERTA',
  'CITA',
  'PAGO',
  'LICENCIA',
  'FICHA_PACIENTE'
);

CREATE TYPE public.nivel_permiso AS ENUM (
  'LECTURA',
  'ESCRITURA',
  'TOTAL'
);

CREATE TYPE public.ambito_permiso AS ENUM (
  'PROPIO',
  'ASIGNADO',
  'EMPRESA',
  'TODOS'
);

CREATE TYPE public.estado_permiso AS ENUM (
  'ACTIVO',
  'REVOCADO',
  'EXPIRADO'
);

-- ---------------------------------------------------------------------------
-- Reemplazo de la tabla
-- ---------------------------------------------------------------------------

DROP TABLE IF EXISTS public.permiso;

CREATE TABLE public.permiso (
  id_permiso serial PRIMARY KEY,

  -- Sujeto: quien recibe el acceso.
  rol_sujeto public.rol_usuario NOT NULL,
  id_sujeto integer NOT NULL,

  -- Recurso: sobre que se aplica.
  tipo_recurso public.tipo_recurso NOT NULL,
  id_recurso integer NOT NULL,

  nivel public.nivel_permiso NOT NULL DEFAULT 'LECTURA',
  ambito public.ambito_permiso NOT NULL DEFAULT 'PROPIO',

  otorgado_por integer NOT NULL REFERENCES public.usuario(id_usuario),
  estado public.estado_permiso NOT NULL DEFAULT 'ACTIVO',

  fecha_otorgado timestamptz NOT NULL DEFAULT now(),
  fecha_revocado timestamptz,

  CONSTRAINT uq_permiso UNIQUE (rol_sujeto, id_sujeto, tipo_recurso, id_recurso),
  CONSTRAINT permiso_revocado_con_fecha CHECK (
    (estado = 'ACTIVO' AND fecha_revocado IS NULL)
    OR (estado <> 'ACTIVO' AND fecha_revocado IS NOT NULL)
  ),

  -- Invariante del taller (CU04 escenario 5a) escrita como restriccion de
  -- datos: la Empresa no puede tener acceso a recursos clinicos. No es una
  -- promesa de interfaz, es una fila que Postgres se niega a crear.
  CONSTRAINT empresa_no_alcanza_clinico CHECK (
    rol_sujeto <> 'EMPRESA'
    OR tipo_recurso NOT IN ('NOTA_CLINICA', 'DIAGNOSTICO', 'PREDIAGNOSTICO')
  )
);

CREATE INDEX idx_permiso_sujeto ON public.permiso(rol_sujeto, id_sujeto);
CREATE INDEX idx_permiso_recurso ON public.permiso(tipo_recurso, id_recurso);
CREATE INDEX idx_permiso_estado ON public.permiso(estado);
CREATE INDEX idx_permiso_otorgado_por ON public.permiso(otorgado_por);

ALTER TABLE public.permiso ENABLE ROW LEVEL SECURITY;

COMMENT ON TABLE public.permiso IS
  'Matriz de permisos (RF04, CU04). id_sujeto e id_recurso son polimorficos a proposito: la tabla no tiene FK porque un permiso puede apuntar a un paciente, una cita o una empresa segun tipo_recurso.';

-- ---------------------------------------------------------------------------
-- Policies
--
-- Solo el administrador de plataforma administra la matriz. Cualquier otro
-- puede ver las filas que le afectan, para entender por que tiene o no acceso,
-- pero no puede concederlo.
-- ---------------------------------------------------------------------------

CREATE POLICY permiso_select ON public.permiso
  FOR SELECT TO authenticated
  USING (
    (SELECT public.es_administrador())
    OR (
      id_sujeto = (SELECT public.mi_usuario_id())
      AND estado = 'ACTIVO'
    )
  );

CREATE POLICY permiso_insert ON public.permiso
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT public.es_administrador()));

CREATE POLICY permiso_update ON public.permiso
  FOR UPDATE TO authenticated
  USING ((SELECT public.es_administrador()))
  WITH CHECK ((SELECT public.es_administrador()));