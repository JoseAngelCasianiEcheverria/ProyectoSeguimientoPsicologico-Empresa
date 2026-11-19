# Portal del paciente: como trabajar sobre la misma base de datos

Documento para el equipo del portal del paciente. El portal del psicologo y el
del paciente son **dos apps distintas en el mismo repositorio**, y las dos
hablan con **la misma base de datos de Supabase**.

Estado al 2026-10-20. Rama base: `frontend` (commit `db8e4cc`).

---

## 0. Como trabajar desde hoy

La rama de trabajo **ya esta creada y publicada**. En GitHub:

| Rama | Commit | Que es |
| :--- | :--- | :--- |
| `origin/frontend-paciente` | `db8e4cc` | La base comun: nucleo compartido, migraciones, diseno, y las pantallas de paciente ya copiadas. |
| `origin/frontend-paciente-v1` | `0f919f2` | El respaldo de la rama anterior del portal del paciente. **No se borra.** Ahi queda el historial original de las pantallas. |

En la maquina de cada uno:

```sh
git fetch origin
git checkout frontend-paciente
git reset --hard origin/frontend-paciente
```

> `git reset --hard` descarta lo que este sin commitear. Si hay algo sin guardar,
> commitearlo o guardarlo antes de ejecutar eso.

Comprobar que quedo bien:

```sh
git log --oneline -1        # db8e4cc
ls lib/core lib/repositories supabase/migrations design
```

Si `lib/core`, `supabase/migrations` o `design` no existen, estas en la rama
vieja: el reset no se aplico.

**No se fusiona nada todavia.** Cada parte avanza en su rama y el merge de los
dos portales lo hace el dueno de `frontend` cuando las dos esten terminadas.

### Lo que NO se debe hacer

- **No borrar** `supabase/`, `design/`, `docs/`, `test/`, `lib/core/`,
  `lib/theme/`, `lib/repositories/`, `lib/psychologist_*.dart`,
  `lib/models/`, `lib/shared/`, `lib/main.dart` ni `lib/register_screen.dart`.
  La rama vieja los habia borrado; por eso se creo la rama nueva.
- **No fusionar** `frontend-paciente` en `frontend` hasta que las dos partes
  esten terminadas.
- **No modificar** `pubspec.yaml` sin avisar: es de todo el proyecto.
- **No escribir** migraciones propias. Si hace falta un cambio de esquema, se
  pide (ver seccion 6).
- **No force-pushear** `frontend-paciente` sin avisar. Si hace falta, avisar
  antes: la rama vieja (`frontend-paciente-v1`) es el respaldo.

---

## 1. Dos apps, un repositorio

| Entry point | App | Como se ejecuta |
| :--- | :--- | :--- |
| `lib/main.dart` | Portal del psicologo | `flutter run -t lib/main.dart` |
| `lib/main_paciente.dart` | Portal del paciente | `flutter run -t lib/main_paciente.dart` |

Ninguna importa a la otra. Los archivos de `paciente_*.dart` conviven con los
del psicologo, pero no se mezclan en el arbol de widgets.

El portal del paciente conserva su propio sistema visual
(`lib/design_system.dart` y `lib/widgets.dart`). El psicologo usa
`lib/theme/`. **No se mezclan los dos sistemas de diseno.**

---

## 2. Conectarse a la misma base de datos

Proyecto Supabase: **SeguimientoPsicologico**, ref `ertrvlmjpcrjgfwqeglu`,
region us-east-2, Postgres 17.

```sh
cp .env.example .env
```

En `.env` van los mismos valores que usa el portal del psicologo:

```
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

Reglas de la clave:

- **Solo la publishable key.** Nunca la `service_role`: esa salta todas las
  reglas de la base y no debe existir en ningun cliente.
- La publishable key concede el rol `anon`. **Lo que un usuario puede ver o
  escribir lo deciden las politicas RLS de la base, no la app.** Si una
  pantalla muestra un dato, es porque la politica lo permite.
- `.env` no se versiona. Cambiar la clave exige recompilar: los valores se
  leen en tiempo de compilacion con `--dart-define-from-file`.

```sh
flutter pub get
flutter run -t lib/main_paciente.dart --dart-define-from-file=.env
```

### Codigo que ya existe y hay que reutilizar

No escribir un segundo cliente de Supabase ni una segunda autenticacion:

| Archivo | Que es |
| :--- | :--- |
| `lib/core/app_config.dart` | Lee URL y clave. `AppConfig.isConfigured` avisa si falta el `.env`. |
| `lib/core/supabase_client.dart` | `AppSupabase.instance()` devuelve el cliente cacheado. |
| `lib/repositories/auth_service.dart` | `iniciarSesion`, `registrarPsicologo`, `rolActual()`, `cerrarSesion()`. |

`AppSupabase.instance()` es asincrono y cachea la promesa: llamarlo desde dos
sitios a la vez crea dos clientes y se pierde la sesion.

---

## 3. Cuentas de prueba

| Correo | Rol | Contrasena | Id en `usuario` |
| :--- | :--- | :--- | :--- |
| `yani.casiani@mindjora.demo` | PSICOLOGO | `Mindjora-Demo-2026` | 19 |
| `karen.zapata@mindjora.demo` | PACIENTE | `Mindjora-Demo-2026` | 20 |
| `jaider.mercado@mindjora.demo` | PACIENTE | `Mindjora-Demo-2026` | 21 |
| `oscar.flerez@mindjora.demo` | PACIENTE | `Mindjora-Demo-2026` | 22 |

Los correos usan el dominio `.demo`, que no existe: son datos ficticios.
La contrasena antigua `123456` ya no es valida.

### Advertencia: no reejecutar la siembra

**No correr `supabase/migrations/20261016000012_datos_demo.sql` a mano.**
Borra las filas de `usuario` con correo `%.demo` y las vuelve a crear sin
`auth_id`. El vinculo entre la cuenta de Supabase Auth y el perfil de la base
se pierde, y **el login deja de funcionar en las dos apps** hasta volver a
enlazar cada cuenta.

Si hace falta reiniciar los datos, se avisa antes y se vuelve a enlazar
`usuario.auth_id` con `auth.users.id`.

---

## 4. Login y registro reales

### Login

Hoy `paciente_login.dart` solo hace `Navigator.push`: no valida nada. Debe
usar el `AuthService` que ya existe.

```dart
final resultado = await _auth.iniciarSesion(correo, contrasena);
if (!resultado.exito) {
  _mostrarAviso(resultado.textoParaUsuario);
  return;
}
if (await _auth.rolActual() != 'PACIENTE') {
  // La cuenta es de otro rol: se cierra la sesion y no se entra.
  await _auth.cerrarSesion();
  _mostrarAviso('Esta cuenta no tiene acceso al portal de pacientes.');
  return;
}
```

`rolActual()` llama al RPC `mi_rol()`, que es `SECURITY DEFINER` y solo
devuelve la fila propia: no expone roles ajenos.

### Registro

`signUp` con el rol en los metadatos. Un trigger de la base crea `usuario` y
`paciente` en la misma transaccion: si el perfil falla, la cuenta de Auth no
queda huerfana.

```dart
final resultado = await _auth.registrarPsicologo(...); // este metodo es del psicologo
```

Para el paciente hace falta un metodo equivalente en `AuthService` (o el
equivalente en la app del paciente) que llame a `signUp` con:

```dart
data: {'rol': 'PACIENTE', 'nombre': nombre}
```

**Dependencia:** la migracion `20261019000013_registro_psicologo.sql` tiene que
estar aplicada en la base (SQL Editor) antes de que el registro funcione. Si
no esta aplicada, Supabase devuelve "Database error saving new user" y la
cuenta se crea sin perfil.

### Guardar sesion

`AuthService.cerrarSesion()` cierra la sesion y limpia el cliente cacheado.
Hay que usarlo en el boton "Cerrar Sesion" de `paciente_perfil.dart`, igual
que en el portal del psicologo: si no, la siguiente persona que entre en el
mismo navegador hereda la sesion anterior.

---

## 5. Que puede leer y escribir un paciente

Resumen de las politicas RLS vigentes. Es la lista real, no la teoria: si una
pantalla necesita algo que no esta aqui, es un bloqueo (seccion 6).

| Tabla | Paciente puede |
| :--- | :--- |
| `usuario` | SELECT de su fila. UPDATE de su fila. Nada mas. |
| `paciente` | SELECT de su fila. |
| `cita` | SELECT de las citas donde `id_paciente` es su id. **No puede INSERT ni UPDATE.** |
| `disponibilidad` | SELECT de todas (los horarios del catalogo). |
| `psicologo` | SELECT de todas, **pero sin el nombre**: el nombre vive en `usuario`. |
| `seguimiento_diario` | SELECT e INSERT de los suyos. |
| `tarea_recomendada` | SELECT y UPDATE de las suyas. **No puede INSERT.** |
| `evaluacion_paciente` | SELECT, INSERT y UPDATE de las suyas. |
| `test_psicometrico` | SELECT (`USING (true)`: es una fuga, ver bloqueo 6). |
| `pago` | SELECT y UPDATE de los pagos de sus citas. **No puede INSERT.** |
| `acompanante` | SELECT, INSERT y DELETE de su paciente. |
| `empresa` | SELECT solo si tiene fila en `empresa_usuario` (el paciente no la tiene). |
| `alerta` | Nada. Las alertas son del psicologo. |
| `permiso` | SELECT de las filas propias con `estado = 'ACTIVO'`. |

### Reservar una cita

**Nunca** insertar en `cita` directamente: no hay politica de INSERT y ademas
el horario se bloquea en la base. Se usa el RPC:

```dart
final cita = await cliente.rpc('reservar_slot', {
  'p_id_paciente': idPaciente,
  'p_id_psicologo': idPsicologo,
  'p_id_disponibilidad': idDisponibilidad,
});
```

`reservar_slot` valida que el paciente sea el autenticado, que el horario
pertenezzca a ese profesional y que este libre, y lo toma con un indice unico
parcial: dos reservas simultaneas del mismo slot no pueden existir.

Ese RPC **no valida pago ni licencia corporativa** (el bloqueante B5 sigue
abierto). Para el flujo de pago hay que esperar al punto 6.3.

---

## 6. Bloqueos que hay que pedir al dueno de backend

Ninguno se resuelve en Dart. Estan ordenados por a quien bloquean.

| # | Que falta | Que bloquea |
| :--- | :--- | :--- |
| 6.1 | **Ver el nombre del psicologo.** `usuario_select_own` deja leer solo la fila propia, asi que el paciente no puede ver "Dra. Yani Casiani". Hace falta un RPC o vista `SECURITY DEFINER` tipo `catalogo_psicologos()` que devuelva nombre y tarifa. | `paciente_agenda`, `paciente_diario`, `paciente_sala`, `paciente_tests`, `paciente_detalle_sesion`, `paciente_inicio` |
| 6.2 | **Ver el nombre del acompañante** del paciente. Mismo motivo que 6.1. | `paciente_perfil` |
| 6.3 | **`pago` INSERT.** Hoy el paciente no puede crear el registro de pago de su cita. | `paciente_detalle_sesion` (confirmar y congelar cita) |
| 6.4 | **`cita` UPDATE para el paciente.** La politica es solo del psicologo: el paciente no puede cancelar su propia cita. | `paciente_agenda`, `paciente_detalle_sesion` |
| 6.5 | **`tarea_recomendada` INSERT** para el paciente. | `paciente_diario` (agregar tareas) |
| 6.6 | **Acotar `test_psicometrico`.** Esta en `USING (true)`: cualquier usuario autenticado lee todos los resultados de todos los pacientes. Hoy el catalogo de tests puede leerlos; hay que cerrarlo a los propios. | `paciente_tests` |
| 6.7 | **`empresa` del paciente.** Si el perfil muestra convenio, hace falta fila en `empresa_usuario` o una politica que deje leer la empresa del propio paciente. | `paciente_perfil` |
| 6.8 | **`acompanante.usuario_id` apunta a `usuario`.** Para registrar un acompañante hace falta una fila en `usuario`, y `usuario` no tiene politica de INSERT. Hace falta un RPC de alta de acompañante. | `paciente_registro` |

Nota aparte: la funcion `acompana_a()` esta como stub (`SELECT false`), asi que
el **portal del acompañante** (vista `19_po`, responsabilidad de otra rama) no
funciona. Anotado para que no se pierda.

---

## 7. Que reemplazar en cada pantalla

Hoy todas las pantallas del paciente muestran datos escritos en el codigo.
Cada archivo tiene que leer de la base.

| Archivo | Pantalla | De donde sacan los datos |
| :--- | :--- | :--- |
| `paciente_login.dart` | Login | `AuthService.iniciarSesion` + `rolActual()` |
| `paciente_registro.dart` | Registro | `signUp` con `rol: 'PACIENTE'` (trigger de la migracion 13) + `acompanante` |
| `paciente_inicio.dart` | Dashboard | Proxima cita (`cita` propia), test completado (`evaluacion_paciente`), racha de dias (`seguimiento_diario`), acompanante (`acompanante`) |
| `paciente_agenda.dart` | Catalogo y reserva | `psicologo` + `disponibilidad` + `reservar_slot()` |
| `paciente_detalle_sesion.dart` | Pago y confirmacion | `cita` propia + `pago` (requiere 6.3) |
| `paciente_diario.dart` | Seguimiento diario | INSERT en `seguimiento_diario` + `tarea_recomendada` |
| `paciente_tests.dart` | Bateria de tests | `test_psicometrico` + INSERT en `evaluacion_paciente` |
| `paciente_perfil.dart` | Perfil | `usuario` propia + `paciente` + `acompanante` |
| `paciente_notificaciones.dart` | Avisos | No hay tabla `notificacion`: derivar de `cita.estado_cita` y `pago`, mas Realtime |
| `paciente_sala.dart` | Antesala de sesion | `cita` propia. El enlace a videollamada (RF16) esta fuera de alcance |

Cada pantalla necesita los tres estados de verdad: cargando, vacio y error.
Hoy varias muestran contenido fijo mientras la peticion no ha vuelto.

---

## 8. Datos inventados que hay que borrar

Estas cadenas estan escritas en el codigo y no existen en la base:

- "24 especialistas disponibles", "Especialistas verificados", "Septiembre 2026"
- "Ficha #SV-2049", "RUT 14.520.118-2", "PACIENTE ACTIVO"
- "Karen Lucia Zapata Castillo", "karen.zapata@empresa.com"
- "40 USD", "Total a facturar hoy", "InnovaTech Solutions S.A."
- "Oscar Flerez", "Padre / Tutor designado"
- "Racha de 4 dias", "ALERTA PRIORITARIA - INASISTENCIA", "Hace 25 min"
- "Terapia Individual", "Dra. Yani Casiani", "Psicologa Clinica - Enfoque TCC"

Los nombres que si estan en la base, para contrastar:

| Tabla | Nombres reales |
| :--- | :--- |
| `usuario` (PSICOLOGO) | Yani Casiani |
| `usuario` (PACIENTE) | Karen Lucia Zapata Castano, Jaider Mercado, Oscar Flerez |
| `empresa` | Consultorio Demo Mindjora (`DEMO-MINDJORA`) |

Un identificador inventado es peor que uno feo: si la pantalla muestra
"Ficha #SV-2049" y el backend usa `id_paciente`, el numero no significa nada
y nadie lo puede verificar.

---

## 9. Reglas de trabajo

### Archivos

Puede tocar:

- `lib/paciente_*.dart`
- `lib/design_system.dart` y `lib/widgets.dart`
- `lib/main_paciente.dart`
- `test/paciente_*.dart`

No puede tocar: `lib/core/`, `lib/theme/`, `lib/repositories/`,
`lib/psychologist_*.dart`, `lib/models/`, `lib/shared/`, `lib/main.dart`,
`lib/register_screen.dart`, `supabase/`, `design/`, `docs/`.

Si una pantalla necesita algo del nucleo compartido (por ejemplo un metodo de
`AuthService`), se pide y lo agrega el dueno de `frontend`.

### Antes de entregar

```sh
flutter analyze    # tiene que salir limpio
flutter test       # todo en verde
```

El `analysis_options.yaml` del proyecto sube a **error** cuatro lints:
`unused_import`, `unused_local_variable`, `unused_field` y `dead_code`. Un
aviso no es "casi limpio": rompe el build.

Ademas:

- Prohibido anadir paquetes de generacion de codigo (`build_runner`,
  `freezed`, `json_serializable`). Los modelos van a mano, inmutables, con
  `fromJson` y `copyWith`.
- Nada de `print` en produccion. Nada de datos clinicos en logs.
- Los tests usan dobles, nunca la red.
- El repo es en espanol. Despues de escribir, correr el escaneo de mezcla de
  idiomas:

```sh
python "$HOME/.config/opencode/scripts/scan_lang_mix.py" lib test
```

### Git

- Rama `frontend-paciente`, creada desde `frontend` (seccion 0).
- Commits pequenos, mensajes en espanol, sin secretos y sin `.env`.
- Merge los viernes. Nada de push directo a `main`.
- Avisa antes de un `--force-with-lease` sobre `frontend-paciente`: la rama
  vieja (`frontend-paciente-v1`) es el respaldo de las pantallas originales.

---

## 10. Orden de trabajo

1. **Login real** con guardia de rol y cierre de sesion. Desbloquea todo lo
   demas: sin sesion no hay datos.
2. **`paciente_perfil` y `paciente_inicio`**: leen datos propios, funcionan
   hoy con las politicas actuales.
3. **`paciente_diario` y `paciente_tests`**: hay politicas de INSERT.
4. **`paciente_agenda`**: catalogo y reserva con `reservar_slot()`.
5. **`paciente_detalle_sesion`**: el pago (depende de 6.3).
6. **`paciente_notificaciones`**: hay que decidir que es una notificacion
   (ver seccion 11).
7. **`paciente_sala`**: datos de la cita. La videollamada (RF16) queda fuera.

### Definicion de terminado por pantalla

- Cero datos fijos: todo lo que se ve sale de una consulta.
- Estados de cargando, vacio y error, con los tres implementados.
- Pruebas con dobles que no tocan la red.
- No lee ni escribe nada que las politicas RLS no permitan.
- `flutter analyze` limpio y `flutter test` en verde.

---

## 11. Preguntas abiertas de producto

Estas no se pueden decidir con el codigo: son decisiones de producto. Se
resuelven con quien dirige el producto.

1. **Que es una "notificacion" de un paciente.** No existe la tabla
   `notificacion`. La opcion mas barata es derivarlas de `cita.estado_cita` y
   `pago`, y suscribirse con Realtime a los cambios de `cita` del paciente.
   La alternativa es crear la tabla, y eso es un cambio de esquema.
2. **Que muestra el catalogo de especialistas**: todos los psicologos de la
   plataforma, o solo los de la red de empresas a la que pertenece el
   paciente. Hoy `psicologo` se puede leer completo, asi que el filtro es
   decision de negocio, no tecnica.
3. **La pasarela de pago**: el diseño muestra "metodo de respaldo o copago" y
   "confirmar y congelar cita". Sin la entidad `licencia` (B5) ni una politica
   de `pago` INSERT, la confirmacion real no se puede hacer. Hay que decidir
   si el flujo de pago entra en esta entrega o queda para la siguiente.
