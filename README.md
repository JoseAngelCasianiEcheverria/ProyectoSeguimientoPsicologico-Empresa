# Mindjora

Portal clínico para profesionales de salud mental, desarrollado en Flutter y
Dart para Android, iOS y web.

## Requisitos

- Flutter stable (incluye Dart)
- Android Studio y Android SDK para Android
- Xcode en macOS para compilar iOS
- Chrome para ejecutar en web

## Ejecutar

La configuracion de Supabase se lee en **tiempo de compilacion** desde `.env`,
por eso el flag `--dart-define-from-file` no es opcional: sin el, la app
arranca y muestra el aviso "La app no esta conectada a la base de datos".

```sh
flutter pub get
flutter run -d chrome --no-web-resources-cdn --dart-define-from-file=.env
flutter run -d <device-id> --dart-define-from-file=.env
```

La primera vez, crea el archivo local a partir de la plantilla:

```sh
cp .env.example .env
```

> **El flag `--no-web-resources-cdn` no es opcional en web.** Sin el, el motor
> descarga CanvasKit de `gstatic.com` y la fuente de reserva de
> `fonts.gstatic.com`. La politica de seguridad de contenido no lo permite
> (es una peticion a Google en cada carga, que ademas filtra la IP de quien
> usa la app), y el motor se queda sin arrancar: pantalla en blanco.

## Compilar

```sh
flutter build web --no-web-resources-cdn --dart-define-from-file=.env
flutter build apk --dart-define-from-file=.env
flutter build ios --dart-define-from-file=.env
```

Cambiar la clave de Supabase exige recompilar: no basta con recargar.

`flutter build ios` requiere macOS y Xcode. El proyecto no incluye targets de
escritorio.

## Publicar

### Firma de la app de Android

La build de release **no se puede publicar** con la clave de depuracion: esa
clave es publica en el repositorio de Flutter, asi que cualquiera podria
firmar una version de la app que parece nuestra.

Para publicar, se genera la clave (una sola vez) y se crea
`android/key.properties`, que **no** se versiona:

```sh
keytool -genkey -v -keystore ~/mindjora-release.jks \
        -keyalg RSA -keysize 2048 -validity 10000 -alias mindjora
```

```properties
storePassword=<contrasena del almacen>
keyPassword=<contrasena de la clave>
keyAlias=mindjora
storeFile=/ruta/absoluta/a/mindjora-release.jks
```

Sin ese archivo la build sigue funcionando (para `flutter run --release` en
desarrollo) pero avisa por consola de que el artefacto no es publicable.

### Web: cabeceras de seguridad

`web/index.html` lleva dentro la politica de seguridad de contenido (CSP), que
viaja con la app y funciona en cualquier hosting.

`web/_headers` tiene las cabeceras que **solo** puede poner el servidor: HSTS,
`X-Frame-Options`, `Permissions-Policy` y la CSP completa con
`frame-ancestors 'none'`. Es el formato de Netlify y Cloudflare Pages; en otro
hosting hay que traducirlas. En GitHub Pages no se pueden poner cabeceras
desde el servidor, y lo que no cabe en la etiqueta meta se queda sin cubrir.

El SDK de Supabase en web se carga desde el CDN con la **version fijada y con
SRI**. Al subir el SDK hay que actualizar las dos cosas: la version en el
`script` y el hash `integrity` (es el SHA-384 del archivo exacto que se
descarga).

Las fuentes van en el paquete: Literata, Inter y **Roboto** (esta ultima es
la de reserva del motor; los archivos vienen del SDK de Flutter con licencia
Apache 2.0, en `assets/fonts/Apache-roboto.txt`). Con ellas, la app no hace
ninguna peticion a Google ni a ningun otro tercero.

### Sesion

La sesion se guarda en el almacen seguro del sistema (Keychain en iOS,
Keystore en Android) con `flutter_secure_storage`. En web se usa el
almacenamiento del navegador y la proteccion la da la CSP.

## Verificacion

### En local

```sh
flutter analyze                 # lints; cuatro de ellos son errores
flutter test                    # pruebas
python scripts/buscar_secretos.py            # secretos en todo el arbol
python scripts/verificar_dependencias.py     # dependencias directas al dia
```

### Hook de pre-commit

Para que ningun secreto llegue al repositorio, se instala una vez por
maquina:

```sh
git config core.hooksPath scripts/hooks
```

En Linux y macOS hay que darle permiso de ejecucion:

```sh
chmod +x scripts/hooks/pre-commit
```

Se puede saltar con `git commit --no-verify`, pero solo en una emergencia.

### Integracion continua

`.github/workflows/verificacion.yml` corre en cada push a `frontend` y
`main`, y en cada pull request hacia esas ramas:

| Trabajo | Que hace |
| :--- | :--- |
| Analisis y pruebas | `flutter analyze`, `flutter test`, y el chequeo de dependencias |
| Sin secretos | gitleaks sobre el historial completo, con las excepciones en `.gitleaks.toml` |
| RLS y permisos | `scripts/auditar_rls.sql` contra la base real |

El trabajo de RLS necesita un secreto del repositorio:

```
SUPABASE_DB_URL = postgres://<usuario>:<contrasena>@<host>:5432/<base>
```

Sin ese secreto el trabajo se salta con un aviso, no se finge que se comprobo.

La auditoria falla si cualquier tabla de `public` se queda sin RLS, si queda
una politica de escritura abierta (`USING (true)`), si se abre la lectura de
una tabla que no sea del catalogo publico, o si una funcion `SECURITY
DEFINER` queda ejecutable por `anon`.

### Lo que hay que hacer en el panel de Supabase

Estas cosas no se pueden hacer desde el codigo:

- [ ] **Activar la proteccion de contrasenas filtradas** en Authentication >
      Sign In Providers. Es un aviso del linter de Supabase y no se puede
      activar por SQL.
- [ ] **Revisar los 12 avisos de funciones `SECURITY DEFINER`** que el
      advisor reporta como ejecutables por `authenticated`. La migracion 14
      deja la de `solicitud_psicologo` con permiso solo para `authenticated`,
      pero las demas siguen abiertas a ese rol.
- [ ] **Configurar un CAPTCHA en el alta** (Turnstile). El registro es
      publico y cada intento crea una fila en `usuario`.
- [ ] **Revisar los limites de la API** y el tiempo maximo de consulta, para
      que un script no pueda tumbar la base.


## Estado actual

Esta aplicación abre el portal de administración. Una cuenta con rol
`ADMINISTRADOR` puede revisar las solicitudes pendientes de psicólogos y
aceptarlas; el cambio de rol y el registro de la aprobación los realiza la
función `public.aprobar_solicitud_psicologo(p_id_usuario)` en Supabase.

El portal clínico conservado en el repositorio autentica contra Supabase Auth
y comprueba el rol antes de mostrar el panel del psicólogo. Ese panel lee de
la base el perfil, la agenda y las alertas. El registro de psicólogo crea la
cuenta y deja una solicitud pendiente de validación de la colegiatura: el rol
lo concede la base, no la app.

Las pantallas de acceso, registro y panel del psicólogo siguen el diseño visual
de referencia, son adaptables a móvil y web, e incluyen validación local de
campos. El enlace «Solicitar alta de colegiado» abre el registro profesional.

Pendiente: las alertas, la configuracion de disponibilidad y tarifas siguen
siendo pantallas estaticas; la ficha clinica y el centro de notificaciones
todavia no existen.
