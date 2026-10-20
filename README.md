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
flutter run -d chrome --dart-define-from-file=.env
flutter run -d <device-id> --dart-define-from-file=.env
```

La primera vez, crea el archivo local a partir de la plantilla:

```sh
cp .env.example .env
```

## Compilar

```sh
flutter build web --dart-define-from-file=.env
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

### Sesion

La sesion se guarda en el almacen seguro del sistema (Keychain en iOS,
Keystore en Android) con `flutter_secure_storage`. En web se usa el
almacenamiento del navegador y la proteccion la da la CSP.

## Estado actual

El login autentica contra Supabase Auth de verdad y comprueba el rol: una
cuenta que no es de psicologo no entra al panel. El panel del psicologo lee
de la base el perfil, la agenda y las alertas. El registro de psicologo crea
la cuenta y deja una solicitud pendiente de validacion de la colegiatura: el
rol lo concede la base, no la app.

Las pantallas de acceso, registro y panel del psicólogo siguen el diseño visual
de referencia, son adaptables a móvil y web, e incluyen validación local de
campos. El enlace «Solicitar alta de colegiado» abre el registro profesional.

Pendiente: las alertas, la configuracion de disponibilidad y tarifas siguen
siendo pantallas estaticas; la ficha clinica y el centro de notificaciones
todavia no existen.
