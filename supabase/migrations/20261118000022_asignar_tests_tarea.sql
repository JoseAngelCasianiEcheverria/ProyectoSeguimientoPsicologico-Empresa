-- Asignacion de tests psicometricos como tarea terapeutica.
--
-- APLICAR EN EL SQL EDITOR DESPUES DE LA 21. Es idempotente.
--
-- `tarea_recomendada` tenia SELECT y UPDATE, pero ninguna politica de INSERT:
-- ni el psicologo ni el paciente podian crear tareas. El psicologo asigna el
-- test al paciente, asi que solo el se habilita aqui, y solo para pacientes
-- con los que tiene una cita.
--
-- El 42501 al guardar resultados venia de otra ruta: el psicologo insertaba en
-- `evaluacion_paciente`, cuya politica `evaluacion_insert` solo cubre al
-- paciente. Esa aplicacion desde el portal del psicologo ya no existe; el
-- paciente sigue siendo el unico que escribe sus resultados.

drop policy if exists tarea_insert on public.tarea_recomendada;

create policy tarea_insert on public.tarea_recomendada
  for insert to authenticated
  with check (
    id_psicologo = (select public.mi_psicologo_id())
    and exists (
      select 1
      from public.cita c
      where c.id_paciente = tarea_recomendada.id_paciente
        and c.id_psicologo = (select public.mi_psicologo_id())
    )
  );

comment on policy tarea_insert on public.tarea_recomendada is
  'El psicologo asigna tareas solo a sus pacientes; el paciente no inserta.';
