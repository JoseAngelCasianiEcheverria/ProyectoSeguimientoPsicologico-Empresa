# Plan de Ejecucion - Mindjora Clinica

**Proyecto:** ProyectoSeguimientoPsicologico
**Fecha de elaboracion:** 2026-10-13
**Plazo:** 4 semanas
**Equipo:** 3 personas, 3 horas diarias por persona (~234 h brutas / ~200 h efectivas)

---

## 1. Punto de partida verificado

| Elemento | Estado |
| :--- | :--- |
| Repositorio GitHub | Creado, privado, `main` con baseline |
| Git local | Inicializado, conectado a `origin` |
| Toolchain | Flutter 3.47.3 / Dart 3.13.3 |
| Pantallas existentes | 3 (Login, Registro Psicologo, Home Psicologo) |
| Capa de datos | Inexistente. 0 paquetes de red, 0 repositorios, 0 modelos de dominio |
| Estado global | 100% `setState`. Sin Provider, Riverpod ni Bloc |
| Pruebas | 9 tests de widget. 0 tests unitarios de logica de negocio |
| Supabase | Vacio. Se creara desde cero |

### Deuda tecnica detectada

- `_PrivacyNotice` y `_DashedBorderPainter` estan **duplicados** entre `main.dart` y `register_screen.dart`, con constantes de color repetidas bajo nombres distintos (`_blue` vs `_teal`, ambos `#405E78`).
- `analysis_options.yaml` es la plantilla de `flutter create` sin personalizar; `linter.rules` esta vacio.
- La navegacion interna del home es un `switch` sobre un `int`, no una tabla de rutas. Con 20 vistas esto se rompe.
- El boton "Validar" del codigo de empresa en el registro es decorativo: solo muestra un `SnackBar`.
- La tabla "Seguimiento 100%" es texto fijo, no un calculo.

---

## 2. Decision de arquitectura

### 2.1 Matriz de permisos: modelohibrido (obligatorio)

RF04 pide una tabla centralizada, pero RNF01 exige respuesta menor a 100 ms y las RLS que consultan una tabla por fila son lentas y fragiles. Ademas CU04 escenario 5a exige que el sistema **bloquee** asignar acceso clinico a la Empresa, no que lo acepte.

Por eso el modelo es hibrido:

- **Invariantes duros** (codificados en RLS, no editables): la Empresa nunca accede a `nota_clinica`, `diagnostico` ni `prediagnostico`.
- **Reglas dinamicas** (tabla `permiso`, editables desde la vista admin, que satisface CU04: alcance del acompanante, que representante ve que recurso, quecede el paciente sobre su propio dato.

### 2.2 Bloqueo atomico de agenda

Se resuelve en la base de datos, nunca desde el cliente.

- `CREATE UNIQUE INDEX uq_cita_slot ON cita (id_psicologo, fecha_hora) WHERE estado_cita IN ('PENDIENTE','CONFIRMADA')`
- Funcion `SECURITY DEFINER reservar_slot()` que inserta y captura el conflicto.
- El patron check-then-insert desde Flutter esta prohibido: es exactamente el dobleApartado que la regla de negocio veta.

### 2.3 Motor de alertas (RF13)

Disparador `AFTER INSERT` sobre `seguimiento_diario` en PL/pgSQL. No se usa cron ni Edge Function: es sincronico, responde en menos de 100 ms y cumple RNF07 con Supabase Realtime.

Regla: nivel "Muy Bajo" durante 3 dias consecutivos, o caida mayor o igual al 40% respecto a la media de los ultimos 7 dias. Guarda anti-spam: no vuelve a disparar si ya existe una alerta abierta del mismo tipo para el mismo paciente.

### 2.4 Pre-diagnostico sin IA

HU08 ya esta clasificado como *Could Have* en el MoSCoW. Se implementa **banding clinico deterministico** a partir de los puntajes:

- PHQ-9: 0-4 minimo, 5-9 leve, 10-14 moderada, 15-19 moderadamente grave, 20-27 grave.
- GAD-7: 0-4, 5-9, 10-14, 15-21.
- Cruzado: flag de comorbilidad ansiedad y depression.
- PHQ-9 item 9 mayor que cero: riesgo suicida, genera alerta critica.

Cumple CU08, respeta el aislamiento de la regla "Aislamiento de Recomendaciones" y no introduce dependencias.

### 2.5 Sin generacion de codigo

Nada de `build_runner`, `freezed` ni `json_serializable`. Un fallo de build_runner en la semana 3 cuesta un dia completo. Los modelos se escriben a mano, inmutables, con `fromJson` y `copyWith`.

### 2.6 Prioridad de trabajo en backend

Definir primero la **tabla de permisos**, despues las RLS. Si se hace al reves, el `CREATE POLICY` falla contra tablas que aun no tienen la forma definitiva y se pierde tiempo.

---

## 3. Revision del esquema PostgreSQL propuesto

El patron `usuario` mas extension 1:1 en `psicologo` y `paciente` esta bien disenio, igual que los `CHECK` de integridad. Sin embargo hay seis bloqueantes y siete gaps de schema.

### 3.1 Bloqueantes

| ID | Problema | Impacto |
| :--- | :--- | :--- |
| B1 | `VARCHART(100)` en `paciente` | Error de sintaxis. El schema no se ejecuta. Debe ser `VARCHAR(100)` |
| B2 | No existe indice unico parcial sobre `cita` | RF07 no tiene respaldo. `disponibilidad.estado` mas `cita.estado_cita` permiten doble reserva. Ademas `disponibilidad` usa ventanas de 2 horas, asi que un psicologo con 09:00-11:00 solo admite una cita, cuando la interfaz indica 50 minutos |
| B3 | `permiso` exige `id_psicologo` y `id_paciente` simultaneamente | **El mas grave.** No admite filas de tipo Empresa, ni Paciente hacia Acompanante, ni Administrador. Solo modela pares psicologo-paciente. Ademas `UNIQUE (id_psicologo, id_paciente)` impide tener LECTURA sobre notas y ESCRITURA sobre tareas en el mismo par. Y no tiene `id_acompanante`, lo que rompe RF15 |
| B4 | `acompanante` no tiene FK a `usuario` | RF15 exige que el acompanante inicie sesion. Hoy solo se guardan nombre, telefono y correo como contacto suelto |
| B5 | No existe la entidad licencia | RF06 pide "deduccion de una licencia activa de Empresa" y no hay donde registrar que licencia se consumio. `pago` es 1:1 con `cita` y no tiene `metodo_pago`. Ademas `pago.id_cita UNIQUE` impide reintentar tras un reembolso, aunque el enum `REIMBOLSADO` si existe |
| B6 | `paciente` no tiene `id_empresa` | No se sabe que licencia cubre la sesion ni a que empresa atribuir el consumo. RF14 (reporte consolidado) queda imposible |

### 3.2 Redesign de la tabla permiso

```sql
CREATE TABLE permiso (
  id_permiso     SERIAL PRIMARY KEY,
  rol_sujeto     rol_usuario NOT NULL,
  id_sujeto      INT NOT NULL,
  tipo_recurso   tipo_recurso NOT NULL,
  id_recurso     INT NOT NULL,
  nivel          nivel_permiso NOT NULL DEFAULT 'LECTURA',
  ambito         ambito NOT NULL,
  otorgado_por   INT NOT NULL REFERENCES usuario(id_usuario),
  estado         estado_permiso NOT NULL DEFAULT 'ACTIVO',
  fecha_otorgado TIMESTAMPTZ DEFAULT now(),
  fecha_revocado TIMESTAMPTZ,
  CONSTRAINT uq_permiso UNIQUE (rol_sujeto, id_sujeto, tipo_recurso, id_recurso)
);
```

`estado` es lo que permite revocar, que es el comportamiento que pide RF15.

### 3.3 Gaps de schema

| ID | Falta | Impacto |
| :--- | :--- | :--- |
| G1 | No existe tabla de notas clinicas | `diagnostico` es 1:1 con `cita` y guarda la nota. Un paciente tiene N sesiones, hoy solo se puede escribir una nota por sesion |
| G2 | `test_psicometrico` sin preguntas | Solo tiene `nombre` y `descripcion`. No se puede renderizar PHQ-9 ni GAD-7 desde la base de datos (RF08) |
| G3 | `seguimiento_diario` con `TIMESTAMP` y sin `UNIQUE (id_paciente, fecha)` | La regla de 3 dias consecutivos es incomputable. El paciente puede registrar cinco veces el mismo dia |
| G4 | `nivel_animo INT CHECK 1..10` pero RF13 habla de "Muy Bajo" | Escala numerica contra categorica. La "caida del 40%" sobre 1-10 es ambigua. Decision: guardar 1-10 y derivar bandas `MUY_BAJO`, `BAJO`, `NEUTRAL`, `ALTO`, `MUY_ALTO` |
| G5 | No existe bitacora de auditoria | CU04 paso 6 lo pide de forma literal |
| G6 | `cita` sin `modalidad` | RF05: "seleccionando profesional, modalidad y disponibilidad" |
| G7 | `alerta` sin severidad ni estado | CU11 pide prioridad alta. Sin guarda anti-spam dispara cada dia. Y `id_psicologo NOT NULL` impide el escenario 4a de escalar a Administrador |
| G8 | `empresa` sin codigo tipo | RF01 pide registrar con "ID" y HU02 pide que el psicologo ingrese ese ID. Con `SERIAL` el usuario no puede conocerlo de antemano |

### 3.4 Riesgos de diseno

- **`password VARCHAR(255)` dentro de `usuario`.** En Supabase las contrasenas viven en `auth.users` y nunca en una tabla propia. Guardar hash propio elimina el reset de contrasena, la verificacion por correo y el segundo factor. `usuario.id_usuario` debe ser `uuid` con FK a `auth.users(id)`.
- `cita` tiene `id_disponibilidad` y `fecha_hora`: dos verdades para el mismo instante, van a divergir.
- `estado_disponibilidad` mezcla `CANCELADO` (estado del recurso) con `RESERVADO` (estado de la reserva).

---

## 4. Estrategia de ramas Git

### Ramas

```
main                  baseline y demo. Protegida, nadie hace push directo
backend               esquema, migraciones, RLS, seeds, scripts
frontend              integracion del frontend
frontend-paciente     pantallas del paciente
frontend-psicologo    pantallas del psicologo
frontend-empresa      pantallas de empresa y administrador
```

> Nota tecnica: git no admite `frontend` junto a `frontend/paciente` porque ambos
> colisionan en el espacio de nombres `refs/heads/`. Se usa el nombre plano con
> prefijo, que conserva la misma organizacion.

### Reglas de trabajo

1. Nadie hace push directo a `main`.
2. Cada quien trabaja en su rama y abre PR hacia `main`.
3. PR pequenos, maximo 400 lineas.
4. Merge a `main` cada viernes, obligatorio.

### Regla anti-colision de archivos

Archivos compartidos con dueno unico:

| Dueno | Archivos |
| :--- | :--- |
| Responsable del frontend | `router/`, `theme/`, `shared/widgets/`, `models/`, `pubspec.yaml` |
| Responsable del backend | `supabase/migrations/`, `docs/`, vistas de empresa y administrador |
| Tercer integrante | vistas de paciente, tests, diario, alertas |

Nadie mas abre PR que toque `router.dart`, `theme.dart` o `pubspec.yaml` sin avisar antes. Eso elimina la mayor parte de los conflictos de manera preventiva.

### Onboarding del companero

```
git clone https://github.com/JoseAngelCasianiEcheverria/ProyectoSeguimientoPsicologico.git
cd ProyectoSeguimientoPsicologico
git checkout frontend-paciente
```

Debe agregarse como colaborador del repositorio antes de clonar.

---

## 5. Mapa de las 20 vistas

Derivado de los casos de uso CU01 a CU12 y las features F1 a F6. Pendiente de
confirmar contra el archivo de Figma.

### E1 - Plataforma Corporativa y Gobernanza (5)

1. Login y seleccion de rol
2. Registro de Psicologo (independiente o empresa)
3. Registro de Paciente con acompanante opcional
4. Registro de Empresa (administrador)
5. **Matriz de Permisos (administrador)**

### E2 - Operacion Clinica y Agendamiento (9)

6. Home del Psicologo (agenda)
7. Gestion de disponibilidad y turnos
8. Directorio de pacientes
9. Ficha clinica del paciente
10. Pre-diagnostico y resultados de tests
11. **Tablero de alertas clinicas**
12. Home del Paciente
13. Agendar cita
14. Tests PHQ-9 y GAD-7

### E3 - Seguimiento y Empresa (4)

15. Diario de animo y tareas
16. Checkout y validacion de licencia
17. Reporte consolidado de empresa
18. Vista del acompanante

### Transversal (2)

19. Ajustes de cuenta
20. Videoconsulta y resumen de sesion

---

## 6. Cronograma

### Semana 1 - Cimientos

| Integrante | Tareas |
| :--- | :--- |
| Responsable del frontend | Refactor a `go_router` y Riverpod. Capa de dominio con modelos y repositorios. Design system con tokens y componentes base. Eliminar la duplicacion de `_PrivacyNotice` y `_DashedBorderPainter` |
| Responsable del backend | **Schema v1 limpio** con los seis bloqueantes y los ocho gaps corregidos. RLS de invariantes duros. Seed de PHQ-9 y GAD-7 |
| Tercer integrante | Auth real con cuatro roles y guards de ruta. Vistas 1 a 5 conectadas a base de datos |

**Entregable:** login y registro funcionales contra Supabase, esquema completo, `flutter analyze` sin errores.

### Semana 2 - Nucleo transaccional

| Integrante | Tareas |
| :--- | :--- |
| Responsable del frontend | Funcion `reservar_slot()`. Vistas 6, 7 y 8 |
| Responsable del backend | Vista 5 completa con `permiso` rediseñado y RLS dinamicas |
| Tercer integrante | Vistas 12, 13 y 16: agendar, licencia, confirmar |

**Entregable:** se puede agendar y reservar sin doble Apartado. La licencia se descuenta de forma atomica.

### Semana 3 - Clinico y seguimiento

| Integrante | Tareas |
| :--- | :--- |
| Responsable del frontend | Vistas 9, 10 y 11: ficha clinica, banding diagnostico, tablero de alertas |
| Responsable del backend | Vista 15, disparador PL/pgSQL para RF13 y Realtime. Vista 18 |
| Tercer integrante | Vista 17 sin datos clinicos. RNF01 de permisos por debajo de 100 ms |

**Entregable:** el ciclo clinico completo funciona de extremo a extremo.

### Semana 4 - Cierre y despliegue

| Integrante | Tareas |
| :--- | :--- |
| Responsable del frontend | Vistas 19 y 20, pulido responsive, tests de dominio |
| Responsable del backend | Cobertura igual o superior al 80%. Casos CP-01, CP-02 y CP-03. Auditoria de permisos |
| Tercer integrante | Despliegue de Supabase en produccion, build web y APK, seeds, README y demo |

**Orden de sacrificio si hay rezago:** vista 18 (portal del acompanante), luego
20 (videoconsulta), luego 17 (reporte de empresa).

Nunca se sacrifican la vista 5 (matriz de permisos) ni la 11 (alertas): el
documento de requerimientos las declara como el proceso mas critico.

---

## 7. Fuera de alcance declarado

| Descartado | Sustitucion | Motivo |
| :--- | :--- | :--- |
| IA real para pre-diagnostico | Banding clinico deterministico | HU08 es *Could Have*. Imposible en 200 horas |
| Pasarela de pago real | Licencia real mas pago directo simulado con bandera en BD | Una semana completa de integracion |
| Videollamada embebida | Deep link o marcador de posicion | El diagrama de carriles ya dice "video-consulta externa" |
| Portal de inicio de sesion del acompanante | Se sacrifica primero en la semana 4 | Es una pila de navegacion paralela completa |
| Notificaciones push moviles | Realtime dentro de la app mas correo | Depende del proceso de revision de Google Play |
| RNF03 de 99.9% de disponibilidad | Medido pero no cumplido | No es verificable en un mes |

---

## 8. Riesgos principales

1. **RLS sobre tabla de permisos.** Es el riesgo tecnico mas alto. Se mitiga con el modelo hibrido de la seccion 2.1.
2. **Pruebas al final.** Una cobertura del 80% sin pruebas desde la semana 1 es inalcanzable. Los tests de dominio arrancan en la semana 1.
3. **La agenda es la ruta critica.** Si `reservar_slot()` falla, se bloquea la mitad del producto. Probarlo primero.
4. **RF13 necesita historial.** Para demostrar la alerta de 3 dias hay que sembrar registros de animo retroactivos en el seed.
5. **Scope creep.** El propio taller pide un Control Control Board. Por escrito: lo que no este en las 20 vistas queda fuera de alcance.