-- Migracion 5: bloqueo atomico de la agenda (B2) y RF07.
--
-- Que estaba mal:
--
-- `cita` no tenia indice unico. `disponibilidad.estado` mas `cita.estado_cita`
-- permiten que dos personas reserven el mismo horario a la vez. El taller lo
-- veta de forma explicita (CU05 / RF07).
--
-- Por que no se arregla con un CHECK: un CHECK se evalua por fila y dos
-- INSERT concurrentes pueden pasar los dos. Hace falta un indice unico, que
-- Postgres evalua bajo lock.
--
-- Decisiones que aqui se toman:
--
-- 1. El indice es PARCIAL: solo cubre citas PENDIENTE y CONFIRMADA. Una cita
--    CANCELADA o COMPLETADA no debe bloquear el horario de nuevo.
--
-- 2. Se revoca el INSERT directo sobre `cita` a `authenticated`. La unica via
--    para crear una cita es `reservar_slot()`. Asi el patron check-then-insert
--    desde Flutter es imposible por construccion, no por recomendacion.
--
-- 3. `disponibilidad.estado` NO se toca. El plan (3.4) senalo que mezclar
--    CANCELADO del recurso con RESERVADO de la reserva es una fuente de
--    verdad duplicada. La reserva se refleja solo en `cita`.
--
-- 4. La validacion de pago o licencia corporativa (CU06 / RF06) NO se
--    implementa aqui: la entidad licencia todavia no existe (B5 pendiente).
--    Queda marcado comohueco explicito, no como forgot.

-- ---------------------------------------------------------------------------
-- Indice unico parcial: el candado real
-- ---------------------------------------------------------------------------

CREATE UNIQUE INDEX IF NOT EXISTS uq_cita_slot
  ON public.cita (id_psicologo, fecha_hora)
  WHERE estado_cita IN ('PENDIENTE', 'CONFIRMADA');

COMMENT ON INDEX public.uq_cita_slot IS
  'Bloquea doble reserva del mismo horario del mismo psicologo (RF07). Parcial a proposito: una cita cancelada o completada no bloquea.';

-- ---------------------------------------------------------------------------
-- La funcion: unica via para crear una cita
-- ---------------------------------------------------------------------------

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
BEGIN
  -- El paciente que reserva debe ser el autenticado.
  IF p_id_paciente <> (SELECT public.mi_usuario_id()) THEN
    RAISE EXCEPTION 'Solo puede reservar sobre su propia cuenta.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- La disponibilidad debe existir, ser de ese psicologo y estar libre.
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

  -- aqui Postgres toma el lock del indice unico. Dos transacciones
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

COMMENT ON FUNCTION public.reservar_slot(integer, integer, integer) IS
  'Reserva atomica de un horario (RF07). HUECO PENDIENTE: no valida pago ni licencia corporativa porque la tabla licencia no existe todavia (B5).';

-- ---------------------------------------------------------------------------
-- Permisos: solo la funcion crea citas
-- ---------------------------------------------------------------------------

REVOKE INSERT ON public.cita FROM authenticated;

GRANT EXECUTE ON FUNCTION public.reservar_slot(integer, integer, integer) TO authenticated;

-- El administrador tambien necesita poder cancelar citas, no crearlas.
REVOKE UPDATE ON public.cita FROM authenticated;
GRANT UPDATE (estado_cita, fecha_hora) ON public.cita TO authenticated;

-- ---------------------------------------------------------------------------
-- Estado de la cita: valores controlados
--
-- Sin esto, el indice parcial depende de que el codigo escriba las cadenas
-- exactas. Un 'pendiente' en minuscula se escapa del indice y el bloqueo deja
-- de funcionar en silencio.
-- ---------------------------------------------------------------------------

ALTER TABLE public.cita
  DROP CONSTRAINT IF EXISTS cita_estado_valido;

ALTER TABLE public.cita
  ADD CONSTRAINT cita_estado_valido CHECK (
    estado_cita IN ('PENDIENTE', 'CONFIRMADA', 'CANCELADA', 'COMPLETADA')
  );

ALTER TABLE public.disponibilidad
  DROP CONSTRAINT IF EXISTS disponibilidad_estado_valido;

ALTER TABLE public.disponibilidad
  ADD CONSTRAINT disponibilidad_estado_valido CHECK (
    estado IN ('DISPONIBLE', 'NO_DISPONIBLE')
  );