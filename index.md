# Portal de empresa Mindjora

Aplicación Flutter web para que una empresa gestione su cuenta dentro de
Mindjora: empleados, solicitudes de alta de psicólogos vinculadas a su código,
nómina, métricas agregadas de atención y horarios de sus psicólogos. Este
mismo portal incluye el acceso del **administrador global**, que aprueba las
empresas registradas y las solicitudes de psicólogos.

Comparte el proyecto de Supabase con el portal del psicólogo y el del
paciente. Este repositorio **no crea el esquema**: solo consume tablas, RPCs y
políticas RLS que viven en la base compartida.

## Ficha

| Dato | Valor |
|------|-------|
| Dominio | `https://empresa.mindjora.me` |
| Repositorio | `ProyectoSeguimientoPsicologico-Empresa` |
| Entry point | `lib/main_empresa.dart` |
| Paquete Flutter | `mindjora_clinica` |
| Backend | Supabase compartido (`ertrvlmjpcrjgfwqeglu`) |
| Despliegue | Render, **Static Site** |
| Build | `bash tools/build_render.sh` → `build/web` |

> Este repo nació como copia del portal del psicólogo. Por eso `lib/` también
> contiene `main.dart`, `main_paciente.dart`, pantallas de paciente y pantallas
> del psicólogo. **El build de Render solo compila `lib/main_empresa.dart`**;
> el resto no se publica desde aquí.

## Flujo de uso

### Empresa

1. La empresa abre `empresa.mindjora.me` y elige **Registrar empresa**.
2. Completa nombre comercial, NIT, sector, teléfono, cantidad de licencias y
   los datos del administrador, incluido el correo y la contraseña.
3. `auth.signUp` crea la cuenta y el trigger `crear_perfil_desde_auth()` crea
   la fila de `public.empresa` y el vínculo en `empresa_usuario`. La empresa
   nace en estado **PENDIENTE**.
4. Mientras espera, la app muestra `CompanyPendingScreen`. Si fue rechazada,
   muestra el motivo.
5. El administrador global aprueba desde **Acceso administrador**. El estado
   pasa a **APROBADA** y la empresa puede iniciar sesión.
6. Ya dentro, la empresa gestiona su panel: perfil, trabajadores, solicitudes,
   nómina, métricas y horarios.

El enlace de confirmación de correo se envía con `emailRedirectTo` igual al
origen web desde el que se hizo el registro, para volver a
`empresa.mindjora.me` y no al Site URL general de Supabase.

### Administrador global

1. En la pantalla de acceso elige **Acceso administrador**.
2. Inicia sesión con correo y contraseña. El servicio verifica `es_administrador()`
   contra `public.usuario.rol`; si el rol no es `ADMINISTRADOR`, cierra la sesión.
3. El panel tiene dos pestañas: solicitudes de psicólogos y empresas pendientes.
4. Aprobar o rechazar una empresa llama a `aprobar_empresa`; rechazar exige
   motivo.

## Estructura

| Ruta | Contenido |
|------|-----------|
| `lib/main_empresa.dart` | Entry point del portal empresa y del acceso administrador. Restaura sesión y decide qué pantalla mostrar. |
| `lib/company_login_screen.dart` | Login de empresa y enlaces a registro y acceso administrador. |
| `lib/company_register_screen.dart` | Alta de empresa con estimación de licencias. |
| `lib/company_pending_screen.dart` | Espera o rechazo de la empresa. |
| `lib/company_dashboard_screen.dart` | Panel con pestañas de la empresa. |
| `lib/company_profile_screen.dart` | Perfil de la empresa y gestión de empleados. |
| `lib/company_requests_screen.dart` | Solicitudes de psicólogos filtradas por el código de la empresa. |
| `lib/company_metrics_screen.dart` | Pacientes atendidos por psicólogo y edición de horarios. |
| `lib/company_permissions_screen.dart` | Matriz de permisos de la empresa. |
| `lib/admin_login_screen.dart` | Login del administrador global. |
| `lib/admin_requests_screen.dart` | Bandeja de solicitudes de psicólogos (admin). |
| `lib/admin_companies_screen.dart` | Aprobación de empresas pendientes (admin). |
| `lib/repositories/company_service.dart` | Registro, login, estado, trabajadores, nómina, métricas y horarios. |
| `lib/repositories/admin_service.dart` | Login admin, solicitudes y aprobación de empresas. |
| `lib/core/`, `lib/shared/`, `lib/theme/` | Configuración de Supabase, sesión, avisos, widgets y tokens visuales. |
| `lib/input_rules.dart` | Reglas y límites de los campos del formulario. |
| `test/` | Pruebas de widgets, servicios y modelos. |
| `tools/build_render.sh` | Instala Flutter en Render y compila `main_empresa.dart`. |
| `supabase/migrations/` | Migraciones propias del portal empresa. |
| `render.yaml` | Blueprint del Static Site y su dominio. |

## Capa de datos

RPCs y tablas que usa el portal:

| Operación | RPC / tabla |
|-----------|-------------|
| Empresa del usuario | `mi_empresa_id()` |
| Registro y login | `auth.signUp`, `auth.signInWithPassword` |
| Estado de la empresa | `empresa.estado`, `empresa.motivo_rechazo` |
| Trabajadores | `listar_trabajadores_empresa()` |
| Agregar trabajador | `agregar_trabajador_empresa()` |
| Editar salario | `actualizar_salario_trabajador()` |
| Eliminar trabajador | `eliminar_trabajador_empresa()` |
| Activar / inactivar | `cambiar_estado_trabajador()` |
| Nómina de psicólogos | `listar_psicologos_para_nomina()` |
| Solicitudes de la empresa | `solicitud_psicologo` por `empresa_codigo` y estado `PENDIENTE` |
| Aprobar psicólogo | `aprobar_solicitud_psicologo_empresa()` |
| Pacientes atendidos | `pacientes_atendidos_por_psicologo()` |
| Horarios | `guardar_disponibilidad_empresa()` |
| Admin | `es_administrador()`, `aprobar_solicitud_psicologo()`, `aprobar_empresa()` |

Reglas que aplica la base, no la interfaz:

- La empresa solo ve su propia información; `mi_empresa_id()` resuelve el
  vínculo desde la sesión.
- Los horarios que guarda la empresa sobrescriben los futuros del psicólogo.
- Las métricas solo devuelven conteos agregados; nunca datos clínicos.
- La aprobación de empresas y de psicólogos exige rol `ADMINISTRADOR`.

## Configuración local

```sh
cp .env.example .env
# Completar SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY
flutter pub get
flutter run -d chrome --no-web-resources-cdn --dart-define-from-file=.env
```

La configuración se lee en tiempo de compilación con `--dart-define-from-file`;
cambiar una clave exige recompilar. `--no-web-resources-cdn` es obligatorio:
sin él la CSP de `web/index.html` bloquea CanvasKit y la app queda en blanco.

Build de producción:

```sh
flutter build web --release --target lib/main_empresa.dart \
  --no-web-resources-cdn --dart-define-from-file=.env
```

## Pruebas

```sh
flutter analyze
flutter test
```

Cubren, entre otras cosas, el alta de empresa, el login, el estado pendiente,
las solicitudes, las métricas, los horarios, el acceso admin y los widgets
compartidos. Última verificación registrada: `flutter analyze` limpio y
**180/180** pruebas en verde.

## Despliegue en Render

`render.yaml` declara un servicio `web` con `runtime: static`:

- Nombre: `mindjora-empresa`
- Build Command: `bash tools/build_render.sh`
- Publish Directory: `build/web`
- Variables: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (marcadas `sync: false`,
  se cargan en el panel)
- Dominio: `empresa.mindjora.me`

El script descarga Flutter 3.47.9, escribe `.env` desde las variables de Render
y compila con el target `lib/main_empresa.dart`.

> **Importante:** el servicio debe crearse como **Static Site**, no como Web
> Service ni Docker. Si se crea con runtime Docker, Render busca un `Dockerfile`
> y falla con `failed to read dockerfile`.

Después de desplegar, comprobar:

1. `https://empresa.mindjora.me` responde y carga el portal.
2. El dominio aparece verificado en Render con certificado activo.
3. `https://empresa.mindjora.me` está en Supabase → Authentication → URL
   Configuration → Redirect URLs.
4. El Site URL general de Supabase puede seguir apuntando al portal del
   paciente; el alta de empresa envía su propio `emailRedirectTo`.

## Límites conocidos

- El repositorio contiene copias de pantallas de otros portales; no es un
  proyecto limpio de una sola app.
- El esquema de la base no se reconstruye desde este repo: las migraciones son
  parches sobre tablas existentes.
- La nómina es solo consulta y edición de salario; no genera pagos ni
  comprobantes.
- La empresa edita horarios de sus psicólogos, pero no su ficha profesional.
- La estimación de licencias del registro usa valores de demostración hasta
  que exista el servicio de facturación.
- Falta configurar SMTP propio en Supabase Auth para no depender del límite de
  correos del servicio integrado.

## Enlaces

- Portal del psicólogo: `../ProyectoPsicologico`
- Portal del paciente: `../ProyectoSeguimientoPsicologico-Paciente`
- Blueprint: `render.yaml`
- Build: `tools/build_render.sh`
