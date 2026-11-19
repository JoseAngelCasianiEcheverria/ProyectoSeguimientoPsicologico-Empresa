-- Agenda del psicologo: guardar y liberar franjas.
--
-- APLICAR EN EL SQL EDITOR. Es idempotente: se puede volver a aplicar.
--
-- Que hace:
--   1. Permite al psicologo insertar sus propias franjas en `disponibilidad`.
--   2. Permite borrar solo sus propias franjas.
--   3. No toca el SELECT ni el UPDATE: ya existen en 01.
--
-- Por que: la pantalla "Configuracion de practica" guarda la agenda semanal
-- generando franjas futuras. Hasta ahora `disponibilidad` solo tenia SELECT
-- y UPDATE; sin INSERT el guardado fallaba con 42501.

DROP POLICY IF EXISTS disponibilidad_insert ON public.disponibilidad;
CREATE POLICY disponibilidad_insert
  ON public.disponibilidad
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT public.es_administrador())
    OR id_psicologo = (SELECT public.mi_psicologo_id())
  );

DROP POLICY IF EXISTS disponibilidad_delete ON public.disponibilidad;
CREATE POLICY disponibilidad_delete
  ON public.disponibilidad
  FOR DELETE
  TO authenticated
  USING (
    (SELECT public.es_administrador())
    OR id_psicologo = (SELECT public.mi_psicologo_id())
  );

GRANT INSERT, DELETE ON public.disponibilidad TO authenticated;
