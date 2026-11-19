-- ============================================================================
-- Simula el alta de un paciente para probar el portal del psicologo.
--
-- SOLO DESARROLLO. No es una migracion: se pega a mano en el SQL Editor de
-- Supabase y se puede borrar en cualquier momento.
--
-- QUE HACE
--
-- 1. Crea a "Valentina Rios Pena" como paciente. Sin `auth_id`, igual que
--    los pacientes de la siembra: sirve para el portal, pero no puede
--    iniciar sesion.
-- 2. Le agenda una cita con el psicologo `v_psico`. ESTA CITA ES EL
--    VINCULO: `atiende_a()` y el motor de alertas leen de aqui.
-- 3. Le escribe tres dias de animo bajo. Al insertarlos, el trigger
--    `evaluar_deterioro` crea la alerta solo.
--
-- ORDEN
--
-- La cita va antes del seguimiento a proposito: el trigger saca el
-- psicologo de la cita mas reciente del paciente. Si no hay cita, la
-- alerta sale sin psicologo y no aparece en el tablero.
--
-- REQUISITOS
--
-- La migracion 15 debe estar aplicada. Sin ella, la agenda muestra
-- "Paciente" en vez del nombre.
-- ============================================================================

DO $$
DECLARE
  -- Cambia este numero por el id del psicologo con el que vas a entrar.
  v_psico    constant integer     := 23;
  v_nombre   constant text        := 'Valentina Rios Pena';
  v_email    constant text        := 'valentina.rios@mindjora.demo';
  v_cita     constant timestamptz := now() + interval '1 day';
  v_paciente integer;
  v_nombre_psico text;
BEGIN
  -- 0. El id tiene que ser un psicologo de verdad.
  SELECT u.nombre INTO v_nombre_psico
  FROM public.psicologo p
  JOIN public.usuario u ON u.id_usuario = p.id_psicologo
  WHERE p.id_psicologo = v_psico;

  IF v_nombre_psico IS NULL THEN
    RAISE EXCEPTION 'El id % no es un psicologo registrado.', v_psico;
  END IF;

  -- 1. Persona.
  IF NOT EXISTS (
    SELECT 1 FROM public.usuario WHERE lower(email) = lower(v_email)
  ) THEN
    INSERT INTO public.usuario (nombre, email, rol, fecha_registro)
    VALUES (v_nombre, v_email, 'PACIENTE', now());
  END IF;

  SELECT id_usuario INTO v_paciente
  FROM public.usuario
  WHERE lower(email) = lower(v_email);

  -- 2. Ficha de paciente (el trigger hace lo mismo en un alta real).
  INSERT INTO public.paciente (id_paciente, requiere_acompanante, id_empresa)
  SELECT v_paciente, false, NULL
  WHERE NOT EXISTS (
    SELECT 1 FROM public.paciente WHERE id_paciente = v_paciente
  );

  -- 3. El vinculo: la cita.
  INSERT INTO public.cita (
    id_paciente, id_psicologo, fecha_hora, estado_cita, modalidad, motivo_consulta
  )
  SELECT v_paciente, v_psico, v_cita, 'CONFIRMADA', 'TELECONSULTA', 'Primera consulta'
  WHERE NOT EXISTS (
    SELECT 1 FROM public.cita
    WHERE id_psicologo = v_psico AND fecha_hora = v_cita
  );

  IF NOT EXISTS (
    SELECT 1 FROM public.cita
    WHERE id_paciente = v_paciente AND id_psicologo = v_psico
  ) THEN
    RAISE EXCEPTION
      'No se pudo crear la cita: ese horario ya esta ocupado para %.',
      v_nombre_psico;
  END IF;

  -- 4. Tres dias seguidos por debajo de 20: el trigger crea la alerta ALTA.
  INSERT INTO public.seguimiento_diario (
    id_paciente, nivel_animo, es_critico, comentarios, fecha_registro, fecha
  )
  SELECT v_paciente, s.nivel, false, s.comentario, s.fecha::timestamptz, s.fecha
  FROM (VALUES
    (15, (current_date - 2)::date, 'Sin energia'),
    (18, (current_date - 1)::date, 'Dificil despertar'),
    (12, current_date,             'Muy bajo')
  ) AS s(nivel, fecha, comentario)
  WHERE NOT EXISTS (
    SELECT 1 FROM public.seguimiento_diario x
    WHERE x.id_paciente = v_paciente AND x.fecha = s.fecha
  );

  RAISE NOTICE
    'Listo: % (id %) con cita el % y alerta para % (id %).',
    v_nombre, v_paciente, v_cita, v_nombre_psico, v_psico;
END $$;
