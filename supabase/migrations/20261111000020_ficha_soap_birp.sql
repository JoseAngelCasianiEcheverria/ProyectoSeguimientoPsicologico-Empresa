-- Ficha clinica: dos formatos de nota, SOAP y BIRP.
--
-- APLICAR EN EL SQL EDITOR DESPUES DE LA 18. Es idempotente.
--
-- `formato` dice cual eligio el psicologo y `secciones` guarda las cuatro
-- respuestas del formato (S/O/A/P o B/I/R/P). Las columnas antiguas (`notas`,
-- `diagnostico_definitivo`, `plan_terapeutico`) se conservan para no romper
-- filas ni lectores viejos, pero la app nueva escribe en `secciones`.
--
-- La regla de "minimo 30 palabras por campo" se valida en la app: es una regla
-- de captura, no una restriccion de integridad de la base.

ALTER TABLE public.nota_clinica
  ADD COLUMN IF NOT EXISTS formato varchar(8) NOT NULL DEFAULT 'SOAP',
  ADD COLUMN IF NOT EXISTS secciones jsonb NOT NULL DEFAULT '{}'::jsonb;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.nota_clinica'::regclass
      AND conname = 'nota_clinica_formato_valido'
  ) THEN
    ALTER TABLE public.nota_clinica
      ADD CONSTRAINT nota_clinica_formato_valido
      CHECK (formato IN ('SOAP', 'BIRP'));
  END IF;
END
$$;

-- Las fichas viejas no tienen secciones. Se muestran como SOAP sin inventar
-- contenido: S toma las notas, A el diagnostico y P el plan; O queda vacio
-- para que el psicologo lo complete si vuelve a editar.
UPDATE public.nota_clinica
SET secciones = jsonb_build_object(
  'S', notas,
  'O', '',
  'A', diagnostico_definitivo,
  'P', plan_terapeutico
)
WHERE secciones = '{}'::jsonb
  AND (notas <> '' OR diagnostico_definitivo <> '' OR plan_terapeutico <> '');

COMMENT ON COLUMN public.nota_clinica.formato IS
  'Formato de la nota: SOAP o BIRP.';
COMMENT ON COLUMN public.nota_clinica.secciones IS
  'Respuestas del formato elegido. Claves S/O/A/P para SOAP y B/I/R/P para BIRP.';
