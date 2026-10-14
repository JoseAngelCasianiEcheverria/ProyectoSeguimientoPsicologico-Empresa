# Mindjora

Portal clínico para profesionales de salud mental, desarrollado en Flutter y
Dart para Android, iOS y web.

## Requisitos

- Flutter stable (incluye Dart)
- Android Studio y Android SDK para Android
- Xcode en macOS para compilar iOS
- Chrome para ejecutar en web

## Ejecutar

```sh
flutter pub get
flutter run -d chrome
flutter run -d <device-id>
```

## Compilar

```sh
flutter build web
flutter build apk
flutter build ios
```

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
