-- Migracion 10: `reservar_slot` acepta modalidad y motivo (cierra RF05).
--
-- Que estaba mal: la migracion 9 agrego `cita.modalidad` y
-- `cita.motivo_consulta`, pero la unica funcion que inserta citas era
-- `reservar_slot(p_id_paciente, p_id_psicologo, p_id_disponibilidad)`.
-- No podia llenarlas. Toda cita reservada por el flujo real quedaba en
-- PRESENCIAL con motivo vacio, sin importar que eligiera el paciente.
-- RF05 pide "seleccionando profesional, modalidad y disponibilidad".
--
-- Decision de compatibilidad: los dos parametros nuevos tienen DEFAULT, asi
-- que las llamadas de tres argumentos que ya existen siguen funcionando y
-- devuelven PRESENCIAL. No se hizo DROP, se hizo CREATE OR REPLACE, para no
-- perder los permisos y el ACL que se configuraron en la migracion 8.
--
-- Se conservan intactas las cuatro garantias de la version anterior:
--   1. Sin sesion autenticada no se entra (guarda explicita, no `<>`).
--   2. Solo se reserva sobre la propia cuenta.
--   3. El horario debe existir, ser del psicologo indicado y estar DISPONIBLE.
--   4. La colision de doble reserva se reporta como unique_violation.

CREATE OR REPLACE FUNCTION public.reservar_slot(
  p_id_paciente       integer,
  p_id_psicologo      integer,
  p_id_disponibilidad integer,
  p_modalidad         public.tipo_modalidad DEFAULT 'PRESENCIAL',
  p_motivo_consulta   text                   DEFAULT NULL
)
RETURNS cita
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_cita   public.cita;
  v_horario timestamptz;
  v_yo     integer;
BEGIN
  -- Guarda explicita: sin sesion no se entra. El chequeo anterior con `<>`
  -- devolvia NULL y el IF lo dejaba pasar.
  v_yo := (SELECT public.mi_usuario_id());

  IF v_yo IS NULL THEN
    RAISE EXCEPTION 'Sesion no autenticada.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF p_id_paciente IS DISTINCT FROM v_yo THEN
    RAISE EXCEPTION 'Solo puede reservar sobre su propia cuenta.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT d.fecha_hora_inicio
  INTO v_horario
  FROM public.disponibilidad d
  WHERE d.id_disponibilidad = p_id_disponibilidad
    AND d.id_psicologo = p_id_psicologo
    AND d.estado = 'DISPONIBLE';

  IF v_horario IS NULL THEN
    RAISE EXCEPTION
      'El horario no existe, no pertenece a ese profesional, o ya no esta disponible.'
      USING ERRCODE = 'check_violation';
  END IF;

  BEGIN
    INSERT INTO public.cita (
      id_paciente, id_psicologo, id_disponibilidad, fecha_hora,
      estado_cita, modalidad, motivo_consulta
    )
    VALUES (
      p_id_paciente, p_id_psicologo, p_id_disponibilidad, v_horario,
      'PENDIENTE', p_modalidad, p_motivo_consulta
    )
    RETURNING * INTO v_cita;
  EXCEPTION
    WHEN unique_violation THEN
      RAISE EXCEPTION 'Ese horario acaba de ser reservado por otra persona.'
        USING ERRCODE = 'unique_violation';
  END;

  RETURN v_cita;
END
$function$;

COMMENT ON FUNCTION public.reservar_slot(integer, integer, integer, public.tipo_modalidad, text) IS
  'Reserva una cita sobre un horario DISPONIBLE. Acepta modalidad y motivo de consulta (RF05). Solo el propio paciente puede invocarla.';

-- ---------------------------------------------------------------------------
-- La migracion 8 fijo los permisos de la firma de 3 argumentos. CREATE OR
-- REPLACE deja la funcion con los permisos heredados, pero volver a declararlos
-- es barato y evita depender de ese supuesto.
-- ---------------------------------------------------------------------------
REVOKE EXECUTE ON FUNCTION public.reservar_slot(integer, integer, integer, public.tipo_modalidad, text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.reservar_slot(integer, integer, integer, public.tipo_modalidad, text) FROM anon;
GRANT  EXECUTE ON FUNCTION public.reservar_slot(integer, integer, integer, public.tipo_modalidad, text) TO authenticated;

-- ---------------------------------------------------------------------------
-- NO crear un wrapper explicito de 3 argumentos.
--
-- Se intento y rompio la API: una llamada `reservar_slot(1, 2, 3)` quedaba
-- ambigua entre el wrapper y la version de 5 con DEFAULT, y Postgres
-- respondia "function public.reservar_slot(integer, integer, integer) is not
-- unique". Los DEFAULT ya dan la compatibilidad que buscaba el wrapper:
-- una llamada de 3 argumentos resuelve a la version de 5 con PRESENCIAL y
-- motivo NULL. El wrapper era redundante y ademas ambiguo.
--
-- Si alguna vez hace falta una funcion de 3 argumentos con otro nombre
-- explicito, debe llamarse distinto (por ejemplo `reservar_slot_simple`),
-- nunca compartir nombre y aridad con la version con DEFAULT.