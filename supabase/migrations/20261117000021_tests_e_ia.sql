-- Bateria de tests del psicologo y analisis con IA por sesion.
--
-- APLICAR EN EL SQL EDITOR DESPUES DE LA 20. Es idempotente.
--
-- `test_psicometrico` solo tenia `nombre` y `descripcion` (gap G2 del plan).
-- Aqui se agrega `codigo` para que la app encuentre cada instrumento sin
-- depender del texto, y se siembran los cinco de la carpeta TESTS
-- PSICOLOGICOS. Las preguntas viven en la app (`lib/tests/`): la base no las
-- versiona y meter 58 items en filas no aporta nada al psicologo.
--
-- `evaluacion_paciente` guarda el resultado de una cita; se le agrega
-- `respuestas` para conservar lo que marco el paciente item por item.
--
-- `analisis_test_ia` guarda la sugerencia de la IA por sesion: una fila por
-- cita e instrumento. `consumo_ia` lleva el tope diario.

-- 1. Catalogo de instrumentos ------------------------------------------------

alter table public.test_psicometrico
  add column if not exists codigo varchar(16);

create unique index if not exists test_psicometrico_codigo_idx
  on public.test_psicometrico (codigo);

insert into public.test_psicometrico (codigo, nombre, descripcion) values
  ('PHQ-9', 'PHQ-9',
   'Cuestionario sobre la salud del paciente. Depresion en las ultimas 2 '
   'semanas. 9 items, 0 a 27.'),
  ('GAD-7', 'GAD-7',
   'Cuestionario de Trastorno de Ansiedad General. Ansiedad en las ultimas 2 '
   'semanas. 7 items, 0 a 21.'),
  ('PSS-14', 'PSS-14',
   'Escala de Estres Percibido de Cohen, version completa. Ultimo mes. 14 '
   'items, 0 a 56, con 7 items invertidos.'),
  ('ASRS-18', 'ASRS-18',
   'Escala de Auto-Reporte de Sintomas de TDAH en Adultos V1.1. Ultimos 6 '
   'meses. 18 items, 0 a 72.'),
  ('AQ-10', 'AQ-10',
   'Cociente de Espectro Autista para adultos. 10 items, 0 a 10; mas de 6 '
   'puntos recomienda remision.')
on conflict (codigo) do update
  set nombre = excluded.nombre,
      descripcion = excluded.descripcion;

-- 2. Respuestas del paciente -------------------------------------------------

alter table public.evaluacion_paciente
  add column if not exists respuestas jsonb not null default '{}'::jsonb;

-- 3. Analisis de la IA por sesion --------------------------------------------

create table if not exists public.analisis_test_ia (
  id_analisis bigserial primary key,
  id_cita integer not null references public.cita (id_cita) on delete cascade,
  id_psicologo integer not null,
  id_test integer references public.test_psicometrico (id_test),
  instrumento varchar(16) not null,
  puntaje integer not null,
  sugerencia jsonb not null,
  modelo text,
  creado_en timestamptz not null default now(),
  unique (id_cita, instrumento)
);

alter table public.analisis_test_ia enable row level security;

drop policy if exists analisis_test_ia_select on public.analisis_test_ia;
create policy analisis_test_ia_select on public.analisis_test_ia
  for select to authenticated
  using (id_psicologo = public.mi_psicologo_id());

drop policy if exists analisis_test_ia_insert on public.analisis_test_ia;
create policy analisis_test_ia_insert on public.analisis_test_ia
  for insert to authenticated
  with check (id_psicologo = public.mi_psicologo_id());

drop policy if exists analisis_test_ia_update on public.analisis_test_ia;
create policy analisis_test_ia_update on public.analisis_test_ia
  for update to authenticated
  using (id_psicologo = public.mi_psicologo_id())
  with check (id_psicologo = public.mi_psicologo_id());

-- 4. Tope diario de mensajes de IA -------------------------------------------

create table if not exists public.consumo_ia (
  id_psicologo integer not null,
  dia date not null default current_date,
  mensajes integer not null default 0,
  primary key (id_psicologo, dia)
);

alter table public.consumo_ia enable row level security;

drop policy if exists consumo_ia_select on public.consumo_ia;
create policy consumo_ia_select on public.consumo_ia
  for select to authenticated
  using (id_psicologo = public.mi_psicologo_id());

-- El contador solo se mueve por la RPC de abajo o por `service_role`.
drop policy if exists consumo_ia_update on public.consumo_ia;
create policy consumo_ia_update on public.consumo_ia
  for update to authenticated
  using (id_psicologo = public.mi_psicologo_id())
  with check (id_psicologo = public.mi_psicologo_id());

-- La llama la Edge Function `analisis-test` con `service_role`. El psicologo
-- no la ejecuta desde la app: si pudiera, se saltaria el tope.
create or replace function public.registrar_consumo_ia(
  p_psicologo integer,
  p_limite integer default 20
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_mensajes integer;
begin
  if p_psicologo is null then
    raise exception 'Falta el psicologo';
  end if;

  insert into public.consumo_ia (id_psicologo, dia, mensajes)
  values (p_psicologo, current_date, 0)
  on conflict (id_psicologo, dia) do nothing;

  select mensajes into v_mensajes
  from public.consumo_ia
  where id_psicologo = p_psicologo and dia = current_date
  for update;

  if v_mensajes >= p_limite then
    raise exception 'Limite diario de % mensajes de IA alcanzado', p_limite;
  end if;

  update public.consumo_ia
  set mensajes = mensajes + 1
  where id_psicologo = p_psicologo and dia = current_date;

  return p_limite - (v_mensajes + 1);
end;
$$;

revoke all on function public.registrar_consumo_ia(integer, integer)
  from public, anon, authenticated;
grant execute on function public.registrar_consumo_ia(integer, integer)
  to service_role;

comment on table public.analisis_test_ia is
  'Sugerencia de la IA para una sesion. Una fila por cita e instrumento.';
comment on table public.consumo_ia is
  'Mensajes de IA consumidos por psicologo y dia. Tope de 20 en la RPC.';
comment on column public.evaluacion_paciente.respuestas is
  'Respuesta elegida por item, en el orden del instrumento.';
