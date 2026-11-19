-- Migracion 6: motor de alertas tempranas (RF13) y sus prerequisitos.
--
-- G3: `seguimiento_diario` no tenia unicidad por paciente y dia. El paciente
--     podia registrar cinco veces el mismo dia y la regla de "3 dias
--     consecutivos" era incomputable.
--
--     Se agrega columna `fecha` de tipo date para el dia calendario. No se
--     indexa `fecha_registro::date` porque ese cast es STABLE, no IMMUTABLE, y
--     Postgres lo rechaza dentro de un indice (error 42P17). Usar
--     AT TIME ZONE 'UTC' habria definido el dia en UTC, y un registro de las
--     23:30 locales caeria en el dia anterior, moviendo la ventana de 3 dias.
--     La columna explicita no tiene ese problema.
--
--     `fecha` NO lleva DEFAULT: una columna DEFAULT no puede referenciar otra
--     columna de la misma tabla (error 0A000). La app la manda explicita.
--
-- G4: `nivel_animo` era CHECK 1..10. El nombre real de la restriccion es
--     `ck_seguimiento_animo`, no el que genera Postgres por defecto; con el
--     nombre equivocado el DROP IF EXISTS es un no-op silencioso y las dos
--     restricciones conviven, haciendo 0 imposible de guardar.
--
-- G7: `alerta` no tenia severidad ni estado, solo un booleano `atendida`.
--     `id_psicologo NOT NULL` impedia escalar a administrador.
--
-- El disparador va SECURITY DEFINER porque corre en el contexto del paciente
-- que inserta, y el paciente no tiene politica de INSERT sobre `alerta`.

ALTER TABLE public.seguimiento_diario
  ADD COLUMN fecha date;

UPDATE public.seguimiento_diario
SET fecha = fecha_registro::date
WHERE fecha IS NULL;

ALTER TABLE public.seguimiento_diario
  ALTER COLUMN fecha SET NOT NULL;

COMMENT ON COLUMN public.seguimiento_diario.fecha IS
  'Dia calendario local del registro. Es la que indexa la regla de dias consecutivos. fecha_registro guarda el instante exacto.';

ALTER TABLE public.seguimiento_diario
  DROP CONSTRAINT IF EXISTS ck_seguimiento_animo;

ALTER TABLE public.seguimiento_diario
  ADD CONSTRAINT ck_seguimiento_animo
    CHECK (nivel_animo IS NULL OR (nivel_animo >= 0 AND nivel_animo <= 100));

COMMENT ON COLUMN public.seguimiento_diario.nivel_animo IS
  'Escala continua de 0 a 100 segun el diseno. Las bandas se derivan por umbral.';

CREATE UNIQUE INDEX IF NOT EXISTS uq_seguimiento_paciente_dia
  ON public.seguimiento_diario (id_paciente, fecha);

CREATE TYPE public.tipo_alerta AS ENUM (
  'ANIMO_BAJO_CONSECUTIVO',
  'CAIDA_SOSTENIDA'
);

CREATE TYPE public.severidad_alerta AS ENUM (
  'BAJA', 'MEDIA', 'ALTA', 'CRITICA'
);

CREATE TYPE public.estado_alerta AS ENUM (
  'ABIERTA', 'ATENDIDA', 'DESCARTADA'
);

ALTER TABLE public.alerta
  ALTER COLUMN id_psicologo DROP NOT NULL;

ALTER TABLE public.alerta
  ADD COLUMN tipo_alerta public.tipo_alerta NOT NULL DEFAULT 'CAIDA_SOSTENIDA',
  ADD COLUMN severidad public.severidad_alerta NOT NULL DEFAULT 'MEDIA',
  ADD COLUMN estado public.estado_alerta NOT NULL DEFAULT 'ABIERTA';

ALTER TABLE public.alerta DROP COLUMN IF EXISTS atendida;

ALTER TABLE public.alerta
  ADD CONSTRAINT alerta_estado_valido CHECK (
    estado IN ('ABIERTA', 'ATENDIDA', 'DESCARTADA')
  );

CREATE INDEX IF NOT EXISTS idx_alerta_paciente_estado
  ON public.alerta(id_paciente, estado);

CREATE OR REPLACE FUNCTION public.evaluar_deterioro()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_umbral_bajo constant integer := 20;
  v_dias_consecutivos constant integer := 3;
  v_ventana_promedio constant integer := 7;
  v_caida_pct constant numeric := 0.40;
  v_piso_promedio constant numeric := 20;

  v_psicologo integer;
  v_tipo public.tipo_alerta;
  v_severidad public.severidad_alerta;
  v_detalle text;
  v_dias_bajos integer;
  v_promedio numeric;
BEGIN
  IF NEW.nivel_animo IS NULL THEN
    RETURN NEW;
  END IF;

  -- Regla A: animo bajo durante tres dias consecutivos.
  SELECT count(*)
  INTO v_dias_bajos
  FROM public.seguimiento_diario s
  WHERE s.id_paciente = NEW.id_paciente
    AND s.nivel_animo IS NOT NULL
    AND s.nivel_animo < v_umbral_bajo
    AND s.fecha BETWEEN (NEW.fecha - 2) AND NEW.fecha;

  IF v_dias_bajos >= v_dias_consecutivos THEN
    v_tipo := 'ANIMO_BAJO_CONSECUTIVO';
    v_severidad := 'ALTA';
    v_detalle := format(
      'Animo bajo en %s dias consecutivos (ultimo registro: %s de 100).',
      v_dias_consecutivos, NEW.nivel_animo
    );
  ELSE
    -- Regla B: caida del 40 por ciento contra la media de los 7 dias previos.
    -- El piso evita alertas absurdas cuando el promedio es casi cero.
    SELECT avg(s.nivel_animo)
    INTO v_promedio
    FROM public.seguimiento_diario s
    WHERE s.id_paciente = NEW.id_paciente
      AND s.nivel_animo IS NOT NULL
      AND s.fecha BETWEEN (NEW.fecha - v_ventana_promedio) AND (NEW.fecha - 1);

    IF v_promedio IS NOT NULL
       AND v_promedio >= v_piso_promedio
       AND NEW.nivel_animo <= v_promedio * (1 - v_caida_pct) THEN
      v_tipo := 'CAIDA_SOSTENIDA';
      v_severidad := CASE
        WHEN NEW.nivel_animo <= v_promedio * 0.4 THEN 'CRITICA'::public.severidad_alerta
        ELSE 'MEDIA'::public.severidad_alerta
      END;
      v_detalle := format(
        'Caida del %s%% frente a la media de %s dias (%s -> %s).',
        round((1 - (NEW.nivel_animo / v_promedio)) * 100),
        v_ventana_promedio, round(v_promedio), NEW.nivel_animo
      );
    ELSE
      RETURN NEW;
    END IF;
  END IF;

  -- Guarda anti-spam: no repetir si ya hay alerta abierta del mismo tipo.
  IF EXISTS (
    SELECT 1 FROM public.alerta a
    WHERE a.id_paciente = NEW.id_paciente
      AND a.tipo_alerta = v_tipo
      AND a.estado = 'ABIERTA'
  ) THEN
    RETURN NEW;
  END IF;

  SELECT c.id_psicologo INTO v_psicologo
  FROM public.cita c
  WHERE c.id_paciente = NEW.id_paciente
  ORDER BY c.fecha_hora DESC
  LIMIT 1;

  INSERT INTO public.alerta (id_paciente, id_psicologo, tipo_alerta, severidad, estado, motivo)
  VALUES (NEW.id_paciente, v_psicologo, v_tipo, v_severidad, 'ABIERTA', v_detalle);

  RETURN NEW;
END
$$;

CREATE TRIGGER trg_evaluar_deterioro
  AFTER INSERT ON public.seguimiento_diario
  FOR EACH ROW
  EXECUTE FUNCTION public.evaluar_deterioro();

COMMENT ON FUNCTION public.evaluar_deterioro() IS
  'RF13. Alerta si el animo esta bajo 3 dias seguidos o cae 40 por ciento contra la media de 7 dias. Sincrono, sin cron ni Edge Function.';

-- ---------------------------------------------------------------------------
-- SEGUIMIENTO QUE DEBE LLEVAR TODA FUNCION NUEVA
-- ---------------------------------------------------------------------------
--
-- Supabase aplica por defecto
--   ALTER DEFAULT PRIVILEGES IN SCHEMA public
--     GRANT ALL ON FUNCTIONS TO anon, authenticated, service_role;
--
-- Toda funcion nace con permiso DIRECTO para `anon`. Sin revocar, cualquier
-- cliente sin autenticar puede invocarla por /rest/v1/rpc/.
--
--   REVOKE EXECUTE ON FUNCTION ... FROM PUBLIC;
--   REVOKE EXECUTE ON FUNCTION ... FROM anon;
--
-- Ver migracion 8, que cierra las que quedaron abiertas.