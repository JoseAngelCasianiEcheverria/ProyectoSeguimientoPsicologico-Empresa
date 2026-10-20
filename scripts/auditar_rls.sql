-- Auditoria de permisos y RLS.
--
-- Falla con error si encuentra algo que no deberia pasar. Pensada para
-- correrse en CI contra la base real, con la URL de conexion en un secreto.
--
--   psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f scripts/auditar_rls.sql
--
-- Que comprueba:
--
--   1. Toda tabla de `public` tiene RLS activa. Sin RLS, los permisos por
--      defecto de Supabase (que dan INSERT, UPDATE, DELETE y TRUNCATE a
--      `anon`) dejarian la tabla abierta a internet.
--   2. Ninguna politica de escritura (INSERT, UPDATE, DELETE) es abierta
--      (`USING (true)`). Escribir sin restricion en una tabla clinica es un
--      fallo, pase lo que pase.
--   3. Las unicas tablas que pueden leerse sin filtro son las del catalogo
--      publico, y solo en lectura.
--   4. Ninguna funcion `SECURITY DEFINER` es ejecutable por `anon`.
--
-- La lista de tablas publicas del catalogo se ajusta aqui. Si se abre una
-- tabla nueva al publico, hay que añadirla a proposito, no por descuido.

\set ON_ERROR_STOP on

DO $$
DECLARE
  v_sin_rls text;
  v_escrituras_abiertas text;
  v_lecturas_inesperadas text;
  v_funciones_de_anon text;
  v_publicables text[] := ARRAY[
    'psicologo',
    'disponibilidad',
    'test_psicometrico'
  ];
BEGIN
  -- 1. Tablas sin RLS.
  SELECT string_agg(c.relname, ', ' ORDER BY c.relname)
  INTO v_sin_rls
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relkind IN ('r', 'p')
    AND NOT c.relrowsecurity;

  IF v_sin_rls IS NOT NULL THEN
    RAISE EXCEPTION
      'Tablas de public SIN RLS: %', v_sin_rls;
  END IF;

  -- 2. Politicas de escritura abiertas.
  SELECT string_agg(format('%s (%s)', tablename, policyname), ', ')
  INTO v_escrituras_abiertas
  FROM pg_policies
  WHERE schemaname = 'public'
    AND cmd IN ('INSERT', 'UPDATE', 'DELETE')
    AND (qual = 'true' OR with_check = 'true');

  IF v_escrituras_abiertas IS NOT NULL THEN
    RAISE EXCEPTION
      'Politicas de escritura abiertas: %', v_escrituras_abiertas;
  END IF;

  -- 3. Lecturas abiertas fuera del catalogo publico.
  SELECT string_agg(format('%s (%s)', tablename, policyname), ', ')
  INTO v_lecturas_inesperadas
  FROM pg_policies
  WHERE schemaname = 'public'
    AND cmd = 'SELECT'
    AND qual = 'true'
    AND NOT (tablename = ANY (v_publicables));

  IF v_lecturas_inesperadas IS NOT NULL THEN
    RAISE EXCEPTION
      'Tablas con lectura abierta que no son catalogo publico: %',
      v_lecturas_inesperadas;
  END IF;

  -- 4. Funciones SECURITY DEFINER ejecutables por anon.
  SELECT string_agg(p.proname, ', ' ORDER BY p.proname)
  INTO v_funciones_de_anon
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prosecdef
    AND has_function_privilege('anon', p.oid, 'EXECUTE');

  IF v_funciones_de_anon IS NOT NULL THEN
    RAISE EXCEPTION
      'Funciones SECURITY DEFINER ejecutables por anon: %', v_funciones_de_anon;
  END IF;

  RAISE NOTICE 'Auditoria de RLS: todo correcto.';
END;
$$;
