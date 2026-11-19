-- Foto de perfil del psicologo.
--
-- APLICAR EN EL SQL EDITOR. Es idempotente: se puede volver a aplicar.
--
-- Que hace:
--
--   1. `usuario.avatar_url` guarda la RUTA del objeto dentro del bucket, no la
--      URL completa. Si el bucket o el proyecto cambian de nombre, las filas
--      siguen sirviendo y la URL se arma al leer.
--   2. Crea el bucket `avatares`: publico de lectura (la foto se muestra sin
--      firmar URLs), 2 MB y solo jpeg, png o webp.
--   3. Politicas de Storage: cada cuenta escribe y borra SOLO dentro de su
--      carpeta `{auth.uid()}/`. Sin esto, cualquier cuenta autenticada podria
--      reemplazar la foto de otra persona.
--
-- Por que `usuario` y no `psicologo`: la foto es de la persona y el paciente
-- tambien tendra una. `usuario_update_own` ya deja que cada cuenta actualice
-- su propia fila, y el trigger de la migracion 14 solo bloquea `rol` y
-- `auth_id`, asi que `avatar_url` es escribible sin tocar el trigger.

ALTER TABLE public.usuario
  ADD COLUMN IF NOT EXISTS avatar_url text;

COMMENT ON COLUMN public.usuario.avatar_url IS
  'Ruta del objeto en el bucket avatares, p. ej. "<uid>/avatar-1729.jpg". Vacia si no tiene foto.';

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'avatares',
  'avatares',
  true,
  2097152,
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE
  SET public = EXCLUDED.public,
      file_size_limit = EXCLUDED.file_size_limit,
      allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Lectura publica: el bucket ya es publico, pero la politica deja explicito
-- que cualquier persona con la URL puede ver la foto.
DROP POLICY IF EXISTS avatar_lectura ON storage.objects;
CREATE POLICY avatar_lectura ON storage.objects
  FOR SELECT TO public
  USING (bucket_id = 'avatares');

DROP POLICY IF EXISTS avatar_alta ON storage.objects;
CREATE POLICY avatar_alta ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'avatares'
    AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
  );

DROP POLICY IF EXISTS avatar_cambio ON storage.objects;
CREATE POLICY avatar_cambio ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'avatares'
    AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
  )
  WITH CHECK (
    bucket_id = 'avatares'
    AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
  );

DROP POLICY IF EXISTS avatar_borrado ON storage.objects;
CREATE POLICY avatar_borrado ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'avatares'
    AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
  );
