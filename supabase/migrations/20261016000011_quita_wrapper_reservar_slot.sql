-- Migracion 11: elimina el wrapper ambiguo de `reservar_slot`.
--
-- Contexto: la migracion 10 creo, ademas de la version de 5 argumentos, un
-- wrapper explicito de 3 argumentos para dar compatibilidad. Fue un error.
--
-- Con los dos definidos a la vez, una llamada `reservar_slot(1, 2, 3)` quedaba
-- ambigua y Postgres respondia:
--
--   ERROR: function public.reservar_slot(integer, integer, integer)
--          is not unique
--
-- El wrapper era redundante: los DEFAULT de la version de 5 ya hacen que una
-- llamada de 3 argumentos resuelva a PRESENCIAL con motivo NULL. Verificado:
--
--   A_3args OK modo=PRESENCIAL motivo=NULL
--
-- DROP ... IF EXISTS porque en una instalacion limpia este DROP no encuentra
-- nada (la migracion 10 ya quedo corregida y nunca creo el wrapper). Es
-- idempotente a proposito.

DROP FUNCTION IF EXISTS public.reservar_slot(integer, integer, integer);

-- LECCION: no crear una funcion que comparta nombre y aridad con otra que
-- tiene parametros con DEFAULT. Postgres no puede desambiguar y falla en
-- tiempo de llamada, no de creacion, asi que el error aparece lejos de la
-- causa. Si hace falta una variante, debe llamarse distinto.