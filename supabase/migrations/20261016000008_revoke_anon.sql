-- Migracion 8: revocar EXECUTE al rol `anon` de forma explicita.
--
-- El REVOKE FROM PUBLIC de la migracion 7 no basto. Supabase aplica por
-- defecto
--
--   ALTER DEFAULT PRIVILEGES IN SCHEMA public
--     GRANT ALL ON FUNCTIONS TO anon, authenticated, service_role;
--
-- asi que cada funcion nueva nace con permiso DIRECTO para `anon`, no solo a
-- traves de PUBLIC. Quitar PUBLIC deja el permiso directo intacto.
--
-- Regla para las migraciones siguientes: toda funcion nueva debe incluir
--
--   REVOKE EXECUTE ON FUNCTION ... FROM PUBLIC;
--   REVOKE EXECUTE ON FUNCTION ... FROM anon;
--
-- o no queda cerrada.
--
-- Verificado tras aplicar: `has_function_privilege('anon', ...)` da false en
-- las doce funciones y true para `authenticated`.

REVOKE EXECUTE ON FUNCTION public.reservar_slot(integer, integer, integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.mi_usuario_id() FROM anon;
REVOKE EXECUTE ON FUNCTION public.mi_rol() FROM anon;
REVOKE EXECUTE ON FUNCTION public.mi_psicologo_id() FROM anon;
REVOKE EXECUTE ON FUNCTION public.mi_empresa_id() FROM anon;
REVOKE EXECUTE ON FUNCTION public.es_administrador() FROM anon;
REVOKE EXECUTE ON FUNCTION public.es_psicologo() FROM anon;
REVOKE EXECUTE ON FUNCTION public.es_paciente() FROM anon;
REVOKE EXECUTE ON FUNCTION public.es_empresa() FROM anon;
REVOKE EXECUTE ON FUNCTION public.acompana_a(integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.atiende_a(integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.evaluar_deterioro() FROM anon;