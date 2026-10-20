-- Endurecimiento de permisos y RLS.
--
-- APLICAR EN EL SQL EDITOR (o con `supabase db push`). Es idempotente: se
-- puede volver a aplicar sin romper nada.
--
-- Contexto: la auditoria del 2026-10-20 mostro que `anon` tiene INSERT,
-- SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES y TRIGGER sobre las 16 tablas
-- de `public`. Ese es el permiso por defecto de Supabase. Con RLS activa
-- eso no importa, salvo por dos cosas:
--
--   1. TRUNCATE no esta sujeto a RLS. Con ese permiso, un anon puede
--      vaciar la base clinica entera sin dejar rastro.
--   2. RLS solo estaba habilitado de forma explicita en 2 de las 16 tablas
--      del repositorio. Las otras 14 se crearon fuera del control de
--      versiones, asi que una tabla nueva sin RLS habria quedado abierta.
--
-- Que resuelve:
--
--   1. Habilita RLS en TODAS las tablas de `public`, y lo deja anotado para
--      las que se creen en el futuro.
--   2. Le quita a `anon` todos los permisos sobre las tablas. La app solo
--      consulta con sesion, asi que no se pierde nada.
--   3. Impide que alguien se cambie su propio `rol` o su `auth_id`.
--   4. Impide que una cita cambie de paciente o de profesional.
--   5. Cierra el catalogo de disponibilidad a los huecos libres.
--   6. El alta ya no se concede a si misma: el rol lo decide la base.

-- ---------------------------------------------------------------------------
-- 1. RLS en todas las tablas de public
-- ---------------------------------------------------------------------------

DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT c.oid::regclass AS tabla
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND c.relkind IN ('r', 'p')
  LOOP
    EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', r.tabla);
  END LOOP;
END $$;

-- ---------------------------------------------------------------------------
-- 2. Permisos: anon no toca las tablas, authenticated no las trunca
-- ---------------------------------------------------------------------------

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM anon;

-- TRUNCATE, TRIGGER y REFERENCES no aportan nada a la app y TRUNCATE se
-- salta el RLS. Se quitan para que un fallo de RLS no sea catastrofico.
REVOKE TRUNCATE, TRIGGER, REFERENCES ON ALL TABLES IN SCHEMA public FROM authenticated;

-- Para que las tablas que se creen en el futuro nazcan con lo mismo.
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  REVOKE TRUNCATE, TRIGGER, REFERENCES ON TABLES FROM authenticated;

-- ---------------------------------------------------------------------------
-- 3. El rol y el vinculo con la cuenta de acceso no se tocan
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.bloquear_campos_de_usuario()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  -- `current_user` es quien ejecuta el UPDATE, no el dueno de la funcion:
  -- por eso la funcion NO es SECURITY DEFINER. Con SECURITY DEFINER
  -- `current_user` seria siempre postgres y el chequeo no serviria.
  IF NEW.rol IS DISTINCT FROM OLD.rol
     AND NOT (SELECT public.es_administrador())
     AND current_user NOT IN ('postgres', 'supabase_admin', 'service_role') THEN
    RAISE EXCEPTION
      'El rol de la cuenta no se puede cambiar desde la sesion.';
  END IF;

  IF NEW.auth_id IS DISTINCT FROM OLD.auth_id
     AND NOT (SELECT public.es_administrador())
     AND current_user NOT IN ('postgres', 'supabase_admin', 'service_role') THEN
    RAISE EXCEPTION
      'El vinculo con la cuenta de acceso no se puede cambiar desde la sesion.';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.bloquear_campos_de_usuario() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.bloquear_campos_de_usuario() TO authenticated;

DROP TRIGGER IF EXISTS trg_bloquear_campos_usuario ON public.usuario;
CREATE TRIGGER trg_bloquear_campos_usuario
  BEFORE UPDATE ON public.usuario
  FOR EACH ROW EXECUTE FUNCTION public.bloquear_campos_de_usuario();

-- ---------------------------------------------------------------------------
-- 4. Una cita no cambia de paciente ni de profesional
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.bloquear_reasignacion_de_cita()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  IF (NEW.id_paciente IS DISTINCT FROM OLD.id_paciente
      OR NEW.id_psicologo IS DISTINCT FROM OLD.id_psicologo)
     AND NOT (SELECT public.es_administrador())
     AND current_user NOT IN ('postgres', 'supabase_admin', 'service_role') THEN
    RAISE EXCEPTION
      'Una cita no se puede reasignar a otro paciente o a otro profesional.';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.bloquear_reasignacion_de_cita() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.bloquear_reasignacion_de_cita() TO authenticated;

DROP TRIGGER IF EXISTS trg_bloquear_reasignacion_cita ON public.cita;
CREATE TRIGGER trg_bloquear_reasignacion_cita
  BEFORE UPDATE ON public.cita
  FOR EACH ROW EXECUTE FUNCTION public.bloquear_reasignacion_de_cita();

-- ---------------------------------------------------------------------------
-- 5. La disponibilidad solo expone huecos libres
-- ---------------------------------------------------------------------------

DROP POLICY IF EXISTS disponibilidad_select ON public.disponibilidad;

CREATE POLICY disponibilidad_select ON public.disponibilidad
  FOR SELECT TO authenticated
  USING (
    estado = 'DISPONIBLE'
    OR id_psicologo = (SELECT public.mi_psicologo_id())
    OR (SELECT public.es_administrador())
  );

-- ---------------------------------------------------------------------------
-- 6. El alta de psicologo pasa por solicitud y revision
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.solicitud_psicologo (
  id_solicitud serial PRIMARY KEY,
  id_usuario integer NOT NULL UNIQUE
    REFERENCES public.usuario(id_usuario) ON DELETE CASCADE,
  nombre text NOT NULL,
  titulo_profesional text,
  numero_colegiatura text,
  telefono text,
  empresa_codigo text,
  enfoques text[] NOT NULL DEFAULT '{}',
  estado varchar(20) NOT NULL DEFAULT 'PENDIENTE',
  fecha_solicitud timestamptz NOT NULL DEFAULT now(),
  revisado_por integer REFERENCES public.usuario(id_usuario),
  fecha_revision timestamptz
);

ALTER TABLE public.solicitud_psicologo ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS solicitud_insert ON public.solicitud_psicologo;
DROP POLICY IF EXISTS solicitud_select ON public.solicitud_psicologo;
DROP POLICY IF EXISTS solicitud_update ON public.solicitud_psicologo;

CREATE POLICY solicitud_insert ON public.solicitud_psicologo
  FOR INSERT TO authenticated
  WITH CHECK (id_usuario = (SELECT public.mi_usuario_id()));

CREATE POLICY solicitud_select ON public.solicitud_psicologo
  FOR SELECT TO authenticated
  USING (
    id_usuario = (SELECT public.mi_usuario_id())
    OR (SELECT public.es_administrador())
  );

CREATE POLICY solicitud_update ON public.solicitud_psicologo
  FOR UPDATE TO authenticated
  USING ((SELECT public.es_administrador()))
  WITH CHECK ((SELECT public.es_administrador()));

-- Las credenciales no pueden vivir en `psicologo`: esa tabla se lee entera
-- con `USING (true)` (el catalogo de especialistas), asi que un telefono o
-- una colegiatura ahi quedan a la vista de cualquier cuenta autenticada.
-- Se traslada lo que haya a la tabla privada y se limpian las columnas.
--
-- El traslado es condicional: la migracion 13 (las columnas) puede no
-- estar aplicada todavia, y esta no debe fallar por eso.
DO $$
DECLARE
  v_cuantas integer;
BEGIN
  SELECT count(*) INTO v_cuantas
  FROM information_schema.columns
  WHERE table_schema = 'public'
    AND table_name = 'psicologo'
    AND column_name IN ('numero_colegiatura', 'telefono', 'titulo_profesional');

  IF v_cuantas = 0 THEN
    RAISE NOTICE 'Las columnas de credenciales no existen en psicologo: nada que trasladar.';
    RETURN;
  END IF;

  IF v_cuantas < 3 THEN
    RAISE EXCEPTION
      'Hay % columnas de credenciales en psicologo y se esperaban 3. Revisa la tabla antes de continuar.',
      v_cuantas;
  END IF;

  EXECUTE $sql$
    INSERT INTO public.solicitud_psicologo (
      id_usuario, nombre, titulo_profesional, numero_colegiatura, telefono,
      estado, fecha_revision
    )
    SELECT
      p.id_psicologo,
      u.nombre,
      p.titulo_profesional,
      p.numero_colegiatura,
      p.telefono,
      'APROBADA',
      now()
    FROM public.psicologo p
    JOIN public.usuario u ON u.id_usuario = p.id_psicologo
    WHERE p.numero_colegiatura IS NOT NULL
       OR p.telefono IS NOT NULL
       OR p.titulo_profesional IS NOT NULL
    ON CONFLICT (id_usuario) DO NOTHING
  $sql$;
END;
$$;

-- El rol lo concede la base, no el cliente. El alta de una cuenta nueva
-- siempre nace como PACIENTE; si el registro pide ser psicologo, lo que se
-- crea es una solicitud pendiente de revision documental.
--
-- Esta version se reemplaza ANTES de quitar las columnas de `psicologo`,
-- para que en ningun momento quede activa una funcion que las use.
CREATE OR REPLACE FUNCTION public.crear_perfil_desde_auth()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_id integer;
  v_solicita_psicologo boolean;
  v_enfoques text[];
  v_nombre text;
BEGIN
  v_solicita_psicologo :=
    upper(coalesce(new.raw_user_meta_data->>'tipo_cuenta', '')) = 'PSICOLOGO';
  v_nombre := coalesce(
    nullif(trim(new.raw_user_meta_data->>'nombre'), ''),
    split_part(new.email, '@', 1)
  );

  IF EXISTS (SELECT 1 FROM public.usuario u WHERE u.auth_id = new.id) THEN
    RETURN new;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.usuario u WHERE lower(u.email) = lower(new.email)
  ) THEN
    RAISE EXCEPTION 'Ya existe un perfil con el correo %.', new.email;
  END IF;

  INSERT INTO public.usuario (nombre, email, rol, auth_id)
  VALUES (v_nombre, new.email, 'PACIENTE'::public.rol_usuario, new.id)
  RETURNING id_usuario INTO v_id;

  IF v_solicita_psicologo THEN
    SELECT coalesce(array_agg(e.valor), '{}')
    INTO v_enfoques
    FROM jsonb_array_elements_text(
      coalesce(new.raw_user_meta_data->'enfoques', '[]'::jsonb)
    ) AS e(valor);

    INSERT INTO public.solicitud_psicologo (
      id_usuario, nombre, titulo_profesional, numero_colegiatura,
      telefono, empresa_codigo, enfoques
    )
    VALUES (
      v_id,
      v_nombre,
      nullif(trim(coalesce(new.raw_user_meta_data->>'titulo_profesional', '')), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'numero_colegiatura', '')), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'telefono', '')), ''),
      nullif(upper(trim(coalesce(new.raw_user_meta_data->>'empresa_codigo', ''))), ''),
      v_enfoques
    );
  ELSE
    INSERT INTO public.paciente (id_paciente, requiere_acompanante, id_empresa)
    VALUES (v_id, false, null);
  END IF;

  RETURN new;
END;
$$;

-- Aprueba una solicitud pendiente: sube el rol y crea el perfil clinico.
-- Solo un administrador, o el dueno de la base desde el SQL Editor.
CREATE OR REPLACE FUNCTION public.aprobar_solicitud_psicologo(p_id_usuario integer)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_id integer;
  v_codigo text;
  v_empresa integer;
BEGIN
  IF NOT (SELECT public.es_administrador())
     AND current_user NOT IN ('postgres', 'supabase_admin', 'service_role') THEN
    RAISE EXCEPTION 'Solo un administrador puede aprobar una solicitud.';
  END IF;

  SELECT s.id_usuario, s.empresa_codigo
  INTO v_id, v_codigo
  FROM public.solicitud_psicologo s
  WHERE s.id_usuario = p_id_usuario AND s.estado = 'PENDIENTE'
  FOR UPDATE;

  IF v_id IS NULL THEN
    RAISE EXCEPTION 'No hay solicitud pendiente para el usuario %.', p_id_usuario;
  END IF;

  IF v_codigo IS NOT NULL THEN
    SELECT e.id_empresa INTO v_empresa
    FROM public.empresa e
    WHERE e.codigo = v_codigo;

    IF v_empresa IS NULL THEN
      RAISE EXCEPTION 'El codigo de empresa % no existe.', v_codigo;
    END IF;
  END IF;

  UPDATE public.usuario
  SET rol = 'PSICOLOGO'::public.rol_usuario
  WHERE id_usuario = v_id;

  INSERT INTO public.psicologo (
    id_psicologo, tarifa_base, es_independiente, id_empresa
  )
  SELECT
    s.id_usuario, 0, v_empresa IS NULL, v_empresa
  FROM public.solicitud_psicologo s
  WHERE s.id_usuario = v_id
  ON CONFLICT (id_psicologo) DO NOTHING;

  UPDATE public.solicitud_psicologo
  SET estado = 'APROBADA',
      fecha_revision = now(),
      revisado_por = (SELECT public.mi_usuario_id())
  WHERE id_usuario = v_id;

  RETURN v_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.aprobar_solicitud_psicologo(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.aprobar_solicitud_psicologo(integer) TO authenticated;

-- Y ahora si, las columnas fuera de `psicologo`.
DROP INDEX IF EXISTS public.uq_psicologo_colegiatura;

ALTER TABLE public.psicologo
  DROP COLUMN IF EXISTS numero_colegiatura,
  DROP COLUMN IF EXISTS telefono,
  DROP COLUMN IF EXISTS titulo_profesional,
  DROP COLUMN IF EXISTS enfoques;

-- La colegiatura sigue siendo unica, pero entre los ya validados.
CREATE UNIQUE INDEX IF NOT EXISTS uq_solicitud_colegiatura
  ON public.solicitud_psicologo (numero_colegiatura)
  WHERE numero_colegiatura IS NOT NULL AND estado = 'APROBADA';

COMMENT ON TABLE public.solicitud_psicologo IS
  'Solicitud de alta como psicologo. El rol lo concede la base tras la revision documental, nunca el cliente.';
