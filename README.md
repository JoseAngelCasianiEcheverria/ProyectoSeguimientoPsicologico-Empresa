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

Las pantallas de acceso, registro y panel del psicólogo siguen el diseño visual
de referencia, son adaptables a móvil y web, e incluyen validación local de
campos. El enlace «Solicitar alta de colegiado» abre el registro profesional.
Tras validar los campos del login se muestra una agenda de demostración con
citas ficticias; ese formulario no autentica realmente al profesional. La
autenticación, recuperación de cuenta, verificación profesional e
institucional, videollamadas, alertas y sincronización de citas requieren
conectar servicios antes de habilitar el acceso a datos clínicos.
