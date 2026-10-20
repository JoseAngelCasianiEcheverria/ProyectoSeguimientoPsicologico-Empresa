-- Registro real de psicologos.
--
-- APLICAR EN EL SQL EDITOR del proyecto (o con `supabase db push`). No se
-- puede aplicar desde la app: el DDL no viaja con la publishable key.
--
-- Que resuelve:
--
-- 1. `register_screen.dart` solo mostraba un SnackBar. Ahora, cuando Supabase
--    Auth crea la cuenta, un trigger crea `usuario` y `psicologo` en la misma
--    transaccion. Si el perfil falla, la cuenta de Auth no queda huerfana.
-- 2. `usuario` no tiene politica de INSERT (se quito en la migracion 1). El
--    trigger corre como SECURITY DEFINER, asi que no hace falta abrirla.
-- 3. `psicologo` no guardaba las credenciales que el formulario ya pide:
--    titulo profesional, colegiatura, telefono y enfoques.

-- ---------------------------------------------------------------------------
-- 1. Credenciales del formulario
-- ---------------------------------------------------------------------------

ALTER TABLE public.psicologo
  ADD COLUMN IF NOT EXISTS titulo_profesional text,
  ADD COLUMN IF NOT EXISTS numero_colegiatura text,
  ADD COLUMN IF NOT EXISTS telefono text,
  ADD COLUMN IF NOT EXISTS enfoques text[] NOT NULL DEFAULT '{}';

-- Una colegiatura no puede estar en dos perfiles. El indice es parcial para
-- no bloquear las filas historicas que se crearon sin el dato.
CREATE UNIQUE INDEX IF NOT EXISTS uq_psicologo_colegiatura
  ON public.psicologo (numero_colegiatura)
  WHERE numero_colegiatura IS NOT NULL;

COMMENT ON COLUMN public.psicologo.numero_colegiatura IS
  'Numero de colegiatura o matricula profesional. Unico cuando existe.';

COMMENT ON COLUMN public.psicologo.enfoques IS
  'Enfoques terapeuticos declarados en el registro.';

-- ---------------------------------------------------------------------------
-- 2. Perfil automatico al registrarse
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.crear_perfil_desde_auth()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_rol_texto text;
  v_rol public.rol_usuario;
  v_id integer;
  v_codigo text;
  v_empresa integer;
  v_enfoques text[];
BEGIN
  v_rol_texto := upper(coalesce(new.raw_user_meta_data->>'rol', 'PACIENTE'));
  IF v_rol_texto NOT IN ('PACIENTE', 'PSICOLOGO') THEN
    RAISE EXCEPTION 'Rol no soportado en el registro: %', v_rol_texto;
  END IF;
  v_rol := v_rol_texto::public.rol_usuario;

  -- El trigger es idempotente por si alguna vez se reejecuta la siembra.
  IF EXISTS (SELECT 1 FROM public.usuario u WHERE u.auth_id = new.id) THEN
    RETURN new;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.usuario u WHERE lower(u.email) = lower(new.email)
  ) THEN
    RAISE EXCEPTION 'Ya existe un perfil con el correo %.', new.email;
  END IF;

  INSERT INTO public.usuario (nombre, email, rol, auth_id)
  VALUES (
    coalesce(
      nullif(trim(new.raw_user_meta_data->>'nombre'), ''),
      split_part(new.email, '@', 1)
    ),
    new.email,
    v_rol,
    new.id
  )
  RETURNING id_usuario INTO v_id;

  IF v_rol = 'PSICOLOGO' THEN
    -- El codigo de empresa lo valida la base, no el boton "Validar" del
    -- formulario, que era decorativo.
    v_codigo := nullif(
      upper(trim(coalesce(new.raw_user_meta_data->>'empresa_codigo', ''))),
      ''
    );
    IF v_codigo IS NOT NULL THEN
      SELECT e.id_empresa INTO v_empresa
      FROM public.empresa e
      WHERE e.codigo = v_codigo;

      IF v_empresa IS NULL THEN
        RAISE EXCEPTION 'El codigo de empresa % no existe.', v_codigo;
      END IF;
    END IF;

    SELECT coalesce(array_agg(e.valor), '{}')
    INTO v_enfoques
    FROM jsonb_array_elements_text(
      coalesce(new.raw_user_meta_data->'enfoques', '[]'::jsonb)
    ) AS e(valor);

    INSERT INTO public.psicologo (
      id_psicologo,
      tarifa_base,
      es_independiente,
      id_empresa,
      titulo_profesional,
      numero_colegiatura,
      telefono,
      enfoques
    )
    VALUES (
      v_id,
      0,
      v_empresa IS NULL,
      v_empresa,
      nullif(trim(coalesce(new.raw_user_meta_data->>'titulo_profesional', '')), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'numero_colegiatura', '')), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'telefono', '')), ''),
      v_enfoques
    );
  ELSIF v_rol = 'PACIENTE' THEN
    INSERT INTO public.paciente (id_paciente, requiere_acompanante, id_empresa)
    VALUES (v_id, false, null);
  END IF;

  RETURN new;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.crear_perfil_desde_auth() FROM PUBLIC;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.crear_perfil_desde_auth();

COMMENT ON FUNCTION public.crear_perfil_desde_auth() IS
  'Crea usuario y su perfil de negocio cuando Supabase Auth registra la cuenta.';
