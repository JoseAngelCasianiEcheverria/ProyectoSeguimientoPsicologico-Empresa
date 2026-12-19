CREATE OR REPLACE FUNCTION public.crear_perfil_desde_auth()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_id integer; v_tipo text; v_enfoques text[]; v_nombre text; v_emp integer;
  v_codigo text; v_licencias integer; v_documento text; v_telefono text;
  v_requiere boolean; v_acompanante jsonb;
BEGIN
  v_tipo := upper(coalesce(new.raw_user_meta_data->>'tipo_cuenta', ''));
  v_nombre := coalesce(nullif(trim(new.raw_user_meta_data->>'nombre'), ''), split_part(new.email, '@', 1));
  v_documento := nullif(trim(coalesce(new.raw_user_meta_data->>'documento', '')), '');
  v_telefono := nullif(trim(coalesce(new.raw_user_meta_data->>'telefono', '')), '');
  v_requiere := lower(coalesce(new.raw_user_meta_data->>'requiere_acompanante', '')) in ('true', '1', 'si', 'sí');
  v_acompanante := new.raw_user_meta_data->'acompanante';

  IF EXISTS (SELECT 1 FROM public.usuario u WHERE u.auth_id = new.id) THEN RETURN new; END IF;
  IF EXISTS (SELECT 1 FROM public.usuario u WHERE lower(u.email) = lower(new.email)) THEN
    RAISE EXCEPTION 'Ya existe un perfil con el correo %.', new.email;
  END IF;

  INSERT INTO public.usuario (nombre, email, rol, auth_id, documento, telefono)
  VALUES (v_nombre, new.email,
    CASE WHEN v_tipo = 'EMPRESA' THEN 'EMPRESA'::public.rol_usuario ELSE 'PACIENTE'::public.rol_usuario END,
    new.id, v_documento, v_telefono)
  RETURNING id_usuario INTO v_id;

  IF v_tipo = 'EMPRESA' THEN
    v_codigo := nullif(upper(trim(coalesce(new.raw_user_meta_data->>'empresa_codigo', ''))), '');
    IF v_codigo IS NULL OR v_codigo !~ '^[A-Z0-9-]{3,20}$' THEN
      v_codigo := 'EMP-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 8));
    END IF;
    v_licencias := CASE WHEN coalesce(new.raw_user_meta_data->>'licencias', '') ~ '^[0-9]{1,6}$'
      THEN (new.raw_user_meta_data->>'licencias')::integer ELSE 1 END;
    IF v_licencias < 1 THEN v_licencias := 1; END IF;
    INSERT INTO public.empresa (
      nombre, descripcion, cantidad, codigo, nit, sector, telefono_contacto, estado)
    VALUES (
      coalesce(nullif(trim(new.raw_user_meta_data->>'empresa_nombre'), ''), v_nombre),
      nullif(trim(coalesce(new.raw_user_meta_data->>'sector', '')), ''),
      v_licencias, v_codigo,
      nullif(upper(trim(coalesce(new.raw_user_meta_data->>'nit', ''))), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'sector', '')), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'telefono', '')), ''),
      'PENDIENTE')
    RETURNING id_empresa INTO v_emp;
    INSERT INTO public.empresa_usuario (id_empresa, id_usuario, rol_en_empresa, estado)
    VALUES (v_emp, v_id, 'ADMINISTRADOR', 'SUSPENDIDO');
  ELSIF v_tipo = 'PSICOLOGO' THEN
    SELECT coalesce(array_agg(e.valor), '{}') INTO v_enfoques
    FROM jsonb_array_elements_text(coalesce(new.raw_user_meta_data->'enfoques', '[]'::jsonb)) AS e(valor);
    INSERT INTO public.solicitud_psicologo (
      id_usuario, nombre, titulo_profesional, numero_colegiatura, telefono, empresa_codigo, enfoques)
    VALUES (v_id, v_nombre,
      nullif(trim(coalesce(new.raw_user_meta_data->>'titulo_profesional', '')), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'numero_colegiatura', '')), ''),
      nullif(trim(coalesce(new.raw_user_meta_data->>'telefono', '')), ''),
      nullif(upper(trim(coalesce(new.raw_user_meta_data->>'empresa_codigo', ''))), ''), v_enfoques);
  ELSE
    INSERT INTO public.paciente (id_paciente, requiere_acompanante, id_empresa) VALUES (v_id, v_requiere, null);
    IF v_acompanante IS NOT NULL AND nullif(trim(coalesce(v_acompanante->>'nombre', '')), '') IS NOT NULL THEN
      INSERT INTO public.acompanante (id_paciente, nombre, parentesco, telefono, email, documento, usuario_id)
      VALUES (v_id, trim(v_acompanante->>'nombre'),
        nullif(trim(coalesce(v_acompanante->>'parentesco', '')), ''),
        nullif(trim(coalesce(v_acompanante->>'telefono', '')), ''),
        nullif(trim(coalesce(v_acompanante->>'email', '')), ''),
        nullif(trim(coalesce(v_acompanante->>'documento', '')), ''), null);
    END IF;
  END IF;
  RETURN new;
END;
$function$;
