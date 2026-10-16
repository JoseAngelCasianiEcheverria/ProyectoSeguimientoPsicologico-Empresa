-- Migracion 4: indices en las claves foraneas.
--
-- El linter de Supabase reporto 16 claves foraneas sin indice. Una FK sin
-- indice obliga a un seq scan por cada join y, sobre todo, hace lento el
-- borrado de la tabla padre.
--
-- No es urgente con tan pocas filas, pero se hace ahora porque es barato y
-- ningun estado intermedio del proyecto deberia arrastrar esto.
--
-- `idx_seguimiento_paciente_fecha` no es solo una FK: es el indice que va a
-- usar el disparador de alertas para leer los ultimos registros del paciente.

CREATE INDEX IF NOT EXISTS idx_acompanante_paciente      ON public.acompanante(id_paciente);
CREATE INDEX IF NOT EXISTS idx_alerta_paciente           ON public.alerta(id_paciente);
CREATE INDEX IF NOT EXISTS idx_alerta_psicologo         ON public.alerta(id_psicologo);
CREATE INDEX IF NOT EXISTS idx_cita_disponibilidad      ON public.cita(id_disponibilidad);
CREATE INDEX IF NOT EXISTS idx_cita_paciente            ON public.cita(id_paciente);
CREATE INDEX IF NOT EXISTS idx_cita_psicologo          ON public.cita(id_psicologo);
CREATE INDEX IF NOT EXISTS idx_disponibilidad_psicologo ON public.disponibilidad(id_psicologo);
CREATE INDEX IF NOT EXISTS idx_evaluacion_cita          ON public.evaluacion_paciente(id_cita);
CREATE INDEX IF NOT EXISTS idx_evaluacion_paciente      ON public.evaluacion_paciente(id_paciente);
CREATE INDEX IF NOT EXISTS idx_evaluacion_test          ON public.evaluacion_paciente(id_test);
CREATE INDEX IF NOT EXISTS idx_psicologo_empresa        ON public.psicologo(id_empresa);
CREATE INDEX IF NOT EXISTS idx_seguimiento_paciente     ON public.seguimiento_diario(id_paciente);
CREATE INDEX IF NOT EXISTS idx_tarea_paciente           ON public.tarea_recomendata(id_paciente);
CREATE INDEX IF NOT EXISTS idx_tarea_psicologo         ON public.tarea_recomendata(id_psicologo);
CREATE INDEX IF NOT EXISTS idx_paciente_empresa        ON public.paciente(id_empresa);
CREATE INDEX IF NOT EXISTS idx_cita_fecha_hora          ON public.cita(fecha_hora);

CREATE INDEX IF NOT EXISTS idx_seguimiento_paciente_fecha
  ON public.seguimiento_diario(id_paciente, fecha_registro DESC);

-- Refresca las estimaciones de filas. `list_tables` de la herramienta MCP
-- reporta `reltuples`, que en una base sin trafico se queda en 0 y hace creer
-- que todo esta vacio. Esto no arregla el problema de fondo, pero deja las
-- cifras correctas hoy.
ANALYZE public.usuario;
ANALYZE public.paciente;
ANALYZE public.empresa;