-- Migracion 7: correccion de seguridad en las funciones SECURITY DEFINER.
--
-- Hallazgo: el ACL de las funciones de las migraciones 1 y 5 era
-- `=X/postgres`, es decir PUBLIC con permiso de EXECUTE. Eso incluye al rol
-- `anon`. Un cliente sin autenticar podia invocar `reservar_slot`.
--
-- Segundo defecto, encadenado con el anterior: sin contexto de autenticacion
-- `mi_usuario_id()` devuelve NULL, y en `reservar_slot` la comprobacion era
--
--     IF p_id_paciente <> (SELECT public.mi_usuario_id()) THEN
--
-- En SQL `cualquiera <> NULL` es NULL, y un IF con NULL no entra. La
-- comprobacion de propiedad se saltaba entera. Con el EXECUTE abierto a anon,
-- eso significaba que un cliente sin autenticar podia reservar citas para
-- cualquier paciente.
--
-- Se corrige por las dos vias: EXECUTE cerrado al resto del mundo, y la
-- comparacion reescrita con IS DISTINCT FROM mas una guarda explicita de
-- sesion nula.

REVOKE EXECUTE ON FUNCTION public.reservar_slot(integer, integer, integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.mi_usuario_id() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.mi_rol() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.mi_psicologo_id() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.mi_empresa_id() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.es_administrador() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.es_psicologo() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.es_paciente() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.es_empresa() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.acompana_a(integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.atiende_a(integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.evaluar_deterioro() FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.mi_usuario_id() TO authenticated;
GRANT EXECUTE ON FUNCTION public.mi_rol() TO authenticated;
GRANT EXECUTE ON FUNCTION public.mi_psicologo_id() TO authenticated;
GRANT EXECUTE ON FUNCTION public.mi_empresa_id() TO authenticated;
GRANT EXECUTE ON FUNCTION public.es_administrador() TO authenticated;
GRANT EXECUTE ON FUNCTION public.es_psicologo() TO authenticated;
GRANT EXECUTE ON FUNCTION public.es_paciente() TO authenticated;
GRANT EXECUTE ON FUNCTION public.es_empresa() TO authenticated;
GRANT EXECUTE ON FUNCTION public.acompana_a(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.atiende_a(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reservar_slot(integer, integer, integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.reservar_slot(
  p_id_paciente integer,
  p_id_psicologo integer,
  p_id_disponibilidad integer
)
RETURNS public.cita
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_cita public.cita;
  v_horario timestamptz;
  v_yo integer;
BEGIN
  v_yo := (SELECT public.mi_usuario_id());

  -- Guarda explicita. El chequeo anterior con `<>` devolvia NULL y el IF lo
  -- dejaba pasar.
  IF v_yo IS NULL THEN
    RAISE EXCEPTION 'Sesion no autenticada.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF p_id_paciente IS DISTINCT FROM v_yo THEN
    RAISE EXCEPTION 'Solo puede reservar sobre su propia cuenta.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT d.fecha_hora_inicio INTO v_horario
  FROM public.disponibilidad d
  WHERE d.id_disponibilidad = p_id_disponibilidad
    AND d.id_psicologo = p_id_psicologo
    AND d.estado = 'DISPONIBLE';

  IF v_horario IS NULL THEN
    RAISE EXCEPTION
      'El horario no existe, no pertenece a ese profesional, o ya no esta disponible.'
      USING ERRCODE = 'check_violation';
  END IF;

  -- Postgres toma el lock del indice unico aqui. Dos transacciones
  -- simultaneas sobre el mismo horario: una entra, la otra recibe
  -- unique_violation. No hay ventana de check-then-insert.
  BEGIN
    INSERT INTO public.cita (
      id_paciente, id_psicologo, id_disponibilidad, fecha_hora, estado_cita
    )
    VALUES (
      p_id_paciente, p_id_psicologo, p_id_disponibilidad, v_horario, 'PENDIENTE'
    )
    RETURNING * INTO v_cita;
  EXCEPTION
    WHEN unique_violation THEN
      RAISE EXCEPTION 'Ese horario acaba de ser reservado por otra persona.'
        USING ERRCODE = 'unique_violation';
  END;

  RETURN v_cita;
END
$$;

REVOKE EXECUTE ON FUNCTION public.evaluar_deterioro() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.evaluar_deterioro() TO authenticated;