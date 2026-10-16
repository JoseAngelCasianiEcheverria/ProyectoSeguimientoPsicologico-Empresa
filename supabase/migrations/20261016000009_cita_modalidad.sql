-- Migracion 9: modalidad y motivo de la cita (G6).
--
-- Que estaba mal: `cita` no tenia columna de modalidad, pero la app la muestra
-- en cada cita ("Presencial", "Teleconsulta"). RF05 pide "seleccionando
-- profesional, modalidad y disponibilidad". Sin la columna, la modalidad solo
-- existe hardcodeada en Dart, que es exactamente la mentira que este proyecto
-- esta eliminando.
--
-- El motivo de consulta tampoco existia. La app lo muestra ("Primera Sesión
-- Evaluación", "Terapia Individual TCC", "Seguimiento Ansiedad Social").
--
-- Sin riesgo: son columnas nuevas. No se toca ninguna existente.

CREATE TYPE public.tipo_modalidad AS ENUM (
  'PRESENCIAL',
  'TELECONSULTA',
  'VIDEO'
);

ALTER TABLE public.cita
  ADD COLUMN modalidad public.tipo_modalidad NOT NULL DEFAULT 'PRESENCIAL',
  ADD COLUMN motivo_consulta text;

COMMENT ON COLUMN public.cita.modalidad IS
  'Modalidad de la atencion (RF05). Valores: PRESENCIAL, TELECONSULTA, VIDEO. La app lo muestra como Presencial / Teleconsulta.';
COMMENT ON COLUMN public.cita.motivo_consulta IS
  'Motivo de la consulta segun lo ve el paciente en la reserva. Opcional.';

-- Indices utiles para la agenda: se filtra por psicologo y se ordena por fecha.
CREATE INDEX IF NOT EXISTS idx_cita_psicologo_fecha
  ON public.cita (id_psicologo, fecha_hora);

-- ---------------------------------------------------------------------------
-- Nota de seguridad heredada de la migracion 6
-- ---------------------------------------------------------------------------
-- Toda funcion nueva debe incluir:
--   REVOKE EXECUTE ON FUNCTION ... FROM PUBLIC;
--   REVOKE EXECUTE ON FUNCTION ... FROM anon;
-- Esta migracion no crea funciones.