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

El patron `usuario` mas extension 1:1 en `psicologo` y `paciente` esta bien disenio, igual que los `CHECK` de integridad. Sin embargo hay **siete bloqueantes y dieciseis gaps** de schema. Los siete bloqueantes y los gaps G1 a G8 estan aqui; los gaps G9 a G16 los destapo el contenido real de las vistas de Figma y estan en la seccion 10.

### 3.1 Bloqueantes

| ID | Problema | Impacto |
| :--- | :--- | :--- |
| B1 | `VARCHART(100)` en `paciente` | Error de sintaxis. El schema no se ejecuta. Debe ser `VARCHAR(100)` |
| B2 | No existe indice unico parcial sobre `cita` | RF07 no tiene respaldo. `disponibilidad.estado` mas `cita.estado_cita` permiten doble reserva. Ademas `disponibilidad` usa ventanas de 2 horas, asi que un psicologo con 09:00-11:00 solo admite una cita, cuando la interfaz indica 50 minutos |
| B3 | `permiso` exige `id_psicologo` y `id_paciente` simultaneamente | **El mas grave.** No admite filas de tipo Empresa, ni Paciente hacia Acompanante, ni Administrador. Solo modela pares psicologo-paciente. Ademas `UNIQUE (id_psicologo, id_paciente)` impide tener LECTURA sobre notas y ESCRITURA sobre tareas en el mismo par. Y no tiene `id_acompanante`, lo que rompe RF15 |
| B4 | `acompanante` no tiene FK a `usuario` | RF15 exige que el acompanante inicie sesion. Hoy solo se guardan nombre, telefono y correo como contacto suelto |
| B5 | No existe la entidad licencia | RF06 pide "deduccion de una licencia activa de Empresa" y no hay donde registrar que licencia se consumio. `pago` es 1:1 con `cita` y no tiene `metodo_pago`. Ademas `pago.id_cita UNIQUE` impide reintentar tras un reembolso, aunque el enum `REIMBOLSADO` si existe |
| B6 | `paciente` no tiene `id_empresa` | No se sabe que licencia cubre la sesion ni a que empresa atribuir el consumo. RF14 (reporte consolidado) queda imposible |
| B7 | `empresa` sin codigo tipo, confirmado por el diseno | La vista `1c_lo` hace login con `CL-84920194-K` o `ENT-042`, la vista `3_reg` pide `RED-SALUD-2024` y la vista `4_alt` genera `EMP-SALUD-2025`. **Sin `empresa.codigo VARCHAR(20) UNIQUE NOT NULL` no existe login de empresa.** Es el unico bloqueante que impide arrancar el producto. Ver G8 y seccion 10 |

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
| G4 | `nivel_animo INT CHECK 1..10` pero RF13 habla de "Muy Bajo" | Escala numerica contra categorica. Decision revisada el 2026-10-14: la vista `10_se` usa un selector continuo de 0 a 100, asi que pasa a `CHECK 0..100` y las bandas `MUY_BAJO`, `BAJO`, `NEUTRAL`, `ALTO` y `MUY_ALTO` se derivan por umbral. Ver G13 en la seccion 10 |
| G5 | No existe bitacora de auditoria | CU04 paso 6 lo pide de forma literal |
| G6 | `cita` sin `modalidad` | RF05: "seleccionando profesional, modalidad y disponibilidad" |
| G7 | `alerta` sin severidad ni estado | CU11 pide prioridad alta. Sin guarda anti-spam dispara cada dia. Y `id_psicologo NOT NULL` impide el escenario 4a de escalar a Administrador |
| G8 | `empresa` sin codigo tipo | RF01 pide registrar con "ID" y HU02 pide que el psicologo ingrese ese ID. Con `SERIAL` el usuario no puede conocerlo de antemano. **Elevado a bloqueante B7** por el diseno |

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

Las seis vistas de autenticacion (tres logins y tres registros) estan repartidas en las tres
ramas de feature, pero todas necesitan los mismos `router.dart`, `theme.dart`, `models/` y
`pubspec.yaml`. Sin dueno unico se pelean por los mismos archivos toda la semana.

| Integrante | Rama | Ownership exclusivo |
| :--- | :--- | :--- |
| **Jose** | `frontend` | `router/`, `theme/`, `shared/widgets/`, `models/`, `core/`, `pubspec.yaml` |
| Integrante 2 | `backend` | `supabase/migrations/`, `supabase/tests/`, `docs/` |
| Integrante 3 | `frontend-paciente` | Vistas `1a_lo`, `2_reg`, `5_das`, `6_cat`, `7_pas`, `8_bat`, `9_sal`, `10_se` |

Nadie mas abre PR que toque `router.dart`, `theme.dart` o `pubspec.yaml` sin avisar antes.
Eso elimina la mayor parte de los conflictos de manera preventiva.

### Rotacion de ramas

Nadie carga con las 20 vistas. La rotacion acordada es:

| Periodo | Integrante 2 | Integrante 3 | Jose |
| :--- | :--- | :--- | :--- |
| Semana 1 | `backend` | `frontend-paciente` | `frontend` (sistema de diseno) |
| Semana 2 | `backend` | `frontend-paciente` | `frontend` y luego `frontend-psicologo` |
| Semana 3 | `frontend-empresa` | `frontend-paciente` | `frontend-psicologo` |
| Semana 4 | `frontend-empresa` | soporte transversal | `frontend-psicologo` |

Jose arranca la semana 1 completo en el sistema de diseno porque **es el bloqueante de todo
lo demas**: sin tokens y componentes base, las tres ramas de feature invarian cada una sus
propios colores y se rompe la consistencia visual del producto.

### Orden de construccion del sistema de diseno

Los componentes se extraen del CSS en este orden, que va de la dependencia mas pesada a la
mas ligera:

1. Tokens de color, tipografia, espaciado, radios y sombras
2. Contenedores: `Card`, `SectionHeader`, `Divider`
3. Formularios: `AppInput`, `AppSelect`, `Toggle`, `Radio`, `Check`
4. Acciones: `PrimaryButton`, `SecondaryButton`, `DestructiveButton`, `Chip`
5. Navegacion: `AppHeader`, `BottomNav`, `AppScaffold`
6. Datos: `ProgressBar`, `BarChart`, `DonutChart`, `ListTile`, `Badge`, `Avatar`
7. Composicion: `Modal`, `Toast`, `EmptyState`, `LoadingState`

### Onboarding del companero

```
git clone https://github.com/JoseAngelCasianiEcheverria/ProyectoSeguimientoPsicologico.git
cd ProyectoSeguimientoPsicologico
git checkout frontend-paciente
```

Debe agregarse como colaborador del repositorio antes de clonar.

---

## 5. Mapa de las 20 vistas

Confirmado contra el CSS y el XML de Figma. **Reemplaza al mapa derivado de CU01-CU12 y
F1-F6 que estaba antes en esta seccion.**

La distribucion real es **E1 = 9, E2 = 7, E3 = 4**. La autenticacion y la gobernanza son la
carga mas pesada del proyecto, no la operacion clinica. El plan anterior estaba
desbalanceado porque ese era un mapa inventado.

### Tabla maestra

| ID | Vista | Rol | Epica | Rama | RF |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `1a_lo` | Login Paciente | Paciente | E1 | `frontend-paciente` | -- |
| `1b_lo` | Login Psicologo | Psicologo | E1 | `frontend-psicologo` | -- |
| `1c_lo` | Login Empresa | Empresa | E1 | `frontend-empresa` | RF01 |
| `2_reg` | Registro de Paciente con acompanante | Paciente | E1 | `frontend-paciente` | RF03, RF15 |
| `3_reg` | Registro de Psicologo | Psicologo | E1 | `frontend-psicologo` | RF02 |
| `4_alt` | Alta de Empresa | Empresa | E1 | `frontend-empresa` | RF01 |
| `5_das` | Dashboard Principal del Paciente | Paciente | E3 | `frontend-paciente` | RF12 |
| `6_cat` | Catalogo de Psicologos y Reserva | Paciente | E2 | `frontend-paciente` | RF05 |
| `7_pas` | Pasarela de Pago y Confirmacion | Paciente | E2 | `frontend-paciente` | RF06, RF09 |
| `8_bat` | Bateria de Tests Pre-consulta | Paciente | E2 | `frontend-paciente` | RF08, RF09 |
| `9_sal` | Sala de Videollamada y Detalle | Paciente | E2 | `frontend-paciente` | -- |
| `10_se` | Seguimiento Diario de Animo y Tareas | Paciente | E3 | `frontend-paciente` | RF12 |
| `12_da` | Dashboard y Agenda del Especialista | Psicologo | E2 | `frontend-psicologo` | RF05 |
| `13_co` | Configuracion de Disponibilidad y Tarifas | Psicologo | E2 | `frontend-psicologo` | RF05 |
| `15_ta` | Tablero de Evolucion y Alertas Tempranas | Psicologo | E3 | `frontend-psicologo` | RF13 |
| `16_pa` | Panel de Empresa y Licencias | Empresa | E1 | `frontend-empresa` | RF14 |
| `17_ma` | Matriz de Permisos y Gobernanza | Administrador | E1 | `frontend-empresa` | RF04 |
| `18_ce` | Centro de Notificaciones y Alertas Push | Psicologo | E3 | `frontend-psicologo` | RF13 |
| `19_po` | Portal Restringido del Acompanante | Acompanante | E1 | `frontend-empresa` | RF15 |
| `11` | Ficha Clinica del Paciente | Psicologo | E2 | `frontend-psicologo` | **RF11** |

### Reparto por rama

| Rama | Vistas | Cantidad |
| :--- | :--- | :--- |
| `frontend-paciente` | `1a_lo`, `2_reg`, `5_das`, `6_cat`, `7_pas`, `8_bat`, `9_sal`, `10_se` | 8 |
| `frontend-psicologo` | `1b_lo`, `3_reg`, `12_da`, `13_co`, `15_ta`, `18_ce`, `11` | 7 |
| `frontend-empresa` | `1c_lo`, `4_alt`, `16_pa`, `17_ma`, `19_po` | 5 |

`19_po` queda en `frontend-empresa` porque su acceso lo gobierna la matriz de permisos, que
es la misma logica de `17_ma`.

### Anomalias de la numeracion

`vista_14` **no existe** en el archivo de Figma: la numeracion salta de 13 a 15. El total
sigue siendo 20 porque hay tres variantes de login en lugar de una. No hay que crear la
vista que falta.

### RF11 no tiene vista propia

`taller:93` declara que sin registro clinico "la plataforma no opera". Sin embargo el
mapeo de historias de usuario contra los requerimientos deja a **RF07, RF09, RF11, RF14 y
RF15 sin ninguna HU asociada**, y por eso ninguna tiene vista.

**Decision:** no se agrega una vista 21. La opcion "Gestion y documentacion" de la vista
`11` abre una **ruta secundaria** con formulario de notas clinicas, diagnostico definitivo
y plan terapeutico. Reutiliza los inputs y cards del sistema de diseno, por lo que cuesta
menos que un frame nuevo y cumple RF11.

### Claims legales pendientes de revision

La vista `17_ma` declara "Cumplimiento Ley 20.584, HIPAA Safe Harbor y GDPR Health Data",
pero la vista `18_ce` describe ese mismo bloque como *placeholder* con borde punteado. Son
textos de relleno, no verificados. **No se publican sin revision legal.**

---

## 6. Cronograma

Reajustado al reparto real de E1 = 9, E2 = 7, E3 = 4. La semana 1 carga las seis vistas de
autenticacion, que es donde esta el 45% del trabajo no clínico.

### Semana 1 - Cimientos

| Integrante | Tareas |
| :--- | :--- |
| Jose | Sistema de diseno completo: tokens, 15 componentes base, `go_router`, Riverpod, capa de dominio. Eliminar la duplicacion de `_PrivacyNotice` y `_DashedBorderPainter`. Personalizar `analysis_options.yaml` |
| Integrante 2 | **Schema v1 limpio** con los siete bloqueantes y los dieciseis gaps corregidos. RLS de invariantes duros. Seed de PHQ-9 y GAD-7 con sus preguntas |
| Integrante 3 | Auth real con cinco roles y guards de ruta. Vistas `1a_lo` y `2_reg` conectadas a base de datos |

**Entregable:** esquema completo, sistema de diseno utilizable, login de paciente
funcionando contra Supabase, `flutter analyze` sin errores.

### Semana 2 - Autenticacion completa y nucleo transaccional

| Integrante | Tareas |
| :--- | :--- |
| Jose | Sistema de diseno cerrado. Vistas `1b_lo`, `1c_lo`, `3_reg`, `4_alt` |
| Integrante 2 | Funcion `reservar_slot()`. Tabla `licencia`, tabla `tarifa` y sus RPC |
| Integrante 3 | Vistas `5_das`, `6_cat`, `7_pas`, `8_bat`: dashboard, reserva, pago y tests |

**Entregable:** las seis vistas de autenticacion completas, se agenda y reserva sin doble
apartado, la licencia se descuenta de forma atomica.

### Semana 3 - Clinico, seguimiento y gobernanza

| Integrante | Tareas |
| :--- | :--- |
| Jose | Vistas `12_da`, `13_co`, `11` mas la ruta secundaria de RF11. Sincronizacion con Google Calendar y Meet |
| Integrante 2 | Vista `17_ma` con `permiso` rediseñado y RLS dinamicas. Disparador PL/pgSQL para RF13 y Realtime |
| Integrante 3 | Vistas `10_se`, `9_sal`, `16_pa` |

**Entregable:** el ciclo clínico completo funciona de extremo a extremo, la matriz de
permisos bloquea el acceso de Empresa y las alertas disparan en menos de 5 segundos.

### Semana 4 - Cierre, integraciones y despliegue

| Integrante | Tareas |
| :--- | :--- |
| Jose | Vistas `15_ta`, `18_ce`, `19_po`. Facturacion B2B. Pulido responsive |
| Integrante 2 | Cobertura igual o superior al 80%. Casos CP-01, CP-02 y CP-03. Auditoria de permisos |
| Integrante 3 | Despliegue de Supabase en produccion, build web y APK, seeds, README y demo |

**Orden de sacrificio si hay rezago:** `9_sal` (antesala), luego `19_po` (portal del
acompanante), luego `13_co` (tarifas).

Nunca se sacrifican `17_ma` (matriz de permisos), `15_ta` (tablero de alertas) ni la ruta
de RF11: el documento de requerimientos declara que sin registro clinico la plataforma no
opera.

---

## 7. Alcance

### 7.1 Incluido por decision del 2026-10-14

Estas dos integraciones aparecen en el diseno pero no existen en el documento de
requerimientos. Se decidio incorporarlas, con las salvedades indicadas.

| ID | Alcance | Vista | Donde | Riesgo |
| :--- | :--- | :--- | :--- | :--- |
| **RF16** | Sincronizacion bidireccional con Google Calendar | `12_da` | Semana 3 | OAuth 2.0, tokens cifrados, resolucion de conflictos. Necesita `GOOGLE_CLIENT_ID` y `GOOGLE_CLIENT_SECRET` |
| **RF17** | Enlace de reunion con Google Meet y estado de suscripcion y facturacion B2B | `12_da`, `16_pa` | Semanas 3 y 4 | Requiere definir proveedor de facturacion. Sin proveedor elegido, la facturacion queda como estado interno persistido, sin emision de documentos |

**Dependencias que hay que conseguir antes de la semana 3:**

- Credenciales OAuth de Google Cloud con la API Calendar habilitada.
- Un subdominio de redirect URI registrado.
- Decision sobre el proveedor de facturacion B2B. Si no se decide, `RF17` se limita a la
  tabla de suscripcion y al estado del ciclo de facturacion, sin integrate a pasarela.
- El nombre "Serena Meet" que aparece en la vista `12_da` es un placeholder. Se interpreta
  como Google Meet.

### 7.2 Fuera de alcance declarado

| Descartado | Sustitucion | Motivo |
| :--- | :--- | :--- |
| IA real para pre-diagnostico | Banding clinico deterministico | HU08 es *Could Have* segun `taller:333`. Imposible en 200 horas |
| Grabaciones de sesion cifradas | No se implementa | La vista `17_ma` las menciona en OPER 2 pero ninguna vista las captura |
| Copiloto Mindjora AI | No se implementa | Texto de marketing sin pantalla asociada |
| Pasarela de pago para pacientes | Licencia real mas pago directo simulado con bandera en BD | Una semana completa de integracion |
| Videollamada embebida | Enlace a Google Meet mas deep link | El diagrama de carriles ya dice "video-consulta externa" |
| Notificaciones push moviles | Realtime dentro de la app mas correo | Depende del proceso de revision de Google Play |
| RNF03 de 99.9% de disponibilidad | Medido pero no cumplido | No es verificable en un mes |
| Claims legales de HIPAA y GDPR | Texto de marcador de posicion | `17_ma` y `18_ce` los declaran como placeholder. Requieren revision legal |

---

## 8. Riesgos principales

1. **RLS sobre tabla de permisos.** Es el riesgo tecnico mas alto. Se mitiga con el modelo hibrido de la seccion 2.1.
2. **Pruebas al final.** Una cobertura del 80% sin pruebas desde la semana 1 es inalcanzable. Los tests de dominio arrancan en la semana 1.
3. **La agenda es la ruta critica.** Si `reservar_slot()` falla, se bloquea la mitad del producto. Probarlo primero.
4. **RF13 necesita historial.** Para demostrar la alerta de 3 dias hay que sembrar registros de animo retroactivos en el seed.
5. **Los exports de Figma no estan versionados.** El CSS y el XML existen solo en una conversacion de chat. Si se pierde, no hay forma de recuperar el diseno. Es la accion previa mas urgente del proyecto.
6. **RF16 y RF17 se incorporaron al alcance el 2026-10-14**, despues de planificar las 4 semanas. Anaden integracion con OAuth, manejo de tokens y un ciclo de facturacion B2B, con dependencias externas que no estan resueltas.
7. **Seis vistas de autenticacion en la semana 1.** Es el bloque de trabajo mas grande del cronograma y el mas expuesto a re-trabajo si el sistema de diseno no esta cerrado primero.
8. **Scope creep.** El propio taller pide un Control Control Board. Por escrito: lo que no este en la seccion 5 ni en la 7.1 queda fuera de alcance.

---

## 9. Sistema de diseno

Extraido del CSS de Figma. Es la especificacion que debe producir `theme/` y
`shared/widgets/`. Jose es el dueno unico de estos archivos.

### 9.1 Color

| Rol | Valor |
| :--- | :--- |
| Fondo de pagina | `#F4F5F2` |
| Fondo alterno | `#F9FAF7` |
| Superficie | `#FFFFFF` |
| Verde de marca | `#2F5D50` |
| Azul tinta | `#3E5A72` |
| Verde de marca oscuro | `#244B41` |
| Borde | `#D0D4CC` |
| Borde deshabilitado | `#E0E4DB` |
| Fondo suave | `#EEF0EA` |
| Fondo suave 2 | `#ECF2ED` |
| Texto principal | `#24313A` y `#191C1B` |
| Texto secundario | `#68777A`, `#4F5A61`, `#4A5560` |
| Placeholder | `#707B82`, `#9CA3AF` |

### 9.2 Color semantico

| Significado | Fondo | Texto | Nota |
| :--- | :--- | :--- | :--- |
| Critico | `#F6EFEC` | `#8C5A4A` | Arcilla desaturada. No es rojo puro |
| Advertencia | `#FAF6EE` | `#A8823C` | Ambar |
| Exito | `#EDF3EE` | `#6E8B72` | Verde suave |
| Purga | -- | `#BA1A1A` | Unico rojo del sistema |
| Grafica principal | -- | `#10B981`, `#34D399`, `#059669`, `#047857` | Serie verde |
| Grafica secundaria | -- | `#F59E0B`, `#FBBF24`, `#92400E`, `#B45309` | Serie ambar |

### 9.3 Tipografia

Dos familias unicamente: **Literata** para titulos y **Inter** para interfaz.

| Rol | Tamano / interlineado | Peso |
| :--- | :--- | :--- |
| Display | 24 / 32 | Semibold |
| H1 grande | 26 / 34 | Semibold |
| H2 | 18 / 24 | Semibold |
| H3 | 16 / 24 | Semibold |
| H4 | 14 / 20 | Semibold |
| Body grande | 14 / 20 | Regular |
| Body | 13 / 18 | Regular |
| Caption | 11 / 16 | Regular |
| Micro | 10 / 14 | Regular |
| Overline | 11 / 14 | Semibold, mayusculas, `letter-spacing` |

### 9.4 Radios y sombras

| Token | Valor |
| :--- | :--- |
| `radiusPill` | 2 px |
| `radiusChip` | 3 px |
| `radiusDefault` | 4 px |
| `radiusFull` | 9999 px (circulos) |
| `shadowAvatar` | `0 1px 2px rgba(0,0,0,0.05)` |
| `shadowHeader` | `0 1px 8px rgba(0,0,0,0.04)` |
| `shadowBottomNav` | `0 -2px 12px rgba(51,65,85,0.05)` |
| `shadowBadgeRing` | `0 0 0 2px #F9FAF7` |

### 9.5 Componentes base

| Componente | Medidas | Notas |
| :--- | :--- | :--- |
| Boton primario | Alto 48, radio 4, fondo `#2F5D50` | Texto 14 semibold blanco |
| Boton secundario | Alto 48, fondo `#FFFFFF` o `#EEF0EA`, borde `#D0D4CC` | |
| Boton destructivo | Alto 48, fondo `#A07869` o `#8C5A4A` | Usado para desvincular acompanante |
| Input | Alto 48, fondo `#FFFFFF` o `#F4F5F2`, borde `#D0D4CC` | Padding 14.5 horizontal |
| Chip | Radio 2, fondo `#EEF0EA` | Variante activa `#2F5D50` |
| Badge y Pill | Radio 2 o 9999 | Seis variantes de fondo definidas |
| Toggle | 44 x 24 | Apagado `#D0D4CC` con perilla izquierda, encendido `#2F5D50` con perilla a 18 px |
| Radio | 13 px, borde 1 px | Seleccionado con punto interior |
| Barra de progreso | Alto 8, fondo `#EEF0EA`, relleno `#2F5D50` | Radio 9999 |
| Barra de grafica | Radio `3px 3px 0 0` | |
| Bottom nav | 4 destinos, alto 56 a 95 | Fondo `rgba(255,255,255,0.95)` con desenfoque |
| Header | Alto variable | Fondo traslucido con desenfoque |

---

## 10. Gaps de base de datos que destapa el diseno

Estos no aparecian en el documento de requerimientos. Salen de leer el contenido real de las
vistas, no solo sus nombres.

| ID | Hallazgo en el diseno | Impacto en el esquema |
| :--- | :--- | :--- |
| **B7** | Login de Empresa acepta `CL-84920194-K` o `ENT-042`. Registro de Psicologo pide `RED-SALUD-2024`. Alta de Empresa genera `EMP-SALUD-2025` | **G8 sube a bloqueante.** Sin `empresa.codigo VARCHAR(20) UNIQUE NOT NULL` no existe login de empresa. HU01 dice literalmente "registrar una Empresa ingresando su ID" |
| **G9** | `12_da` ofrece selector de buffer de 50, 60 o 90 minutos | Falta `psicologo.buffer_minutos INT DEFAULT 50` |
| **G10** | `13_co` muestra tres tarifas simultaneas: Particular 40 USD, Red Corporativa 35 USD y Social | `psicologo.tarifa_base` unico no alcanza. Falta tabla `tarifa` con `id_psicologo`, `tipo`, `monto`, `moneda`, `vigencia_desde`, `vigencia_hasta` |
| **G11** | `10_se` tiene tags de emociones y de desencadenantes | Faltan tablas `emocion` y `trigger` en relacion N:M con `seguimiento_diario` |
| **G12** | `10_se` muestra una barra de ajuste emocional al 32% | `seguimiento_diario_tarea` necesita `progreso INT CHECK 0..100`, no solo `completada BOOLEAN` |
| **G13** | `10_se` usa un selector de energia continua de 0 a 100 | `nivel_animo INT CHECK 1..10` queda obsoleto. Pasa a `CHECK 0..100` y las bandas se derivan |
| **G14** | `12_da` muestra franjas por dia de la semana | `disponibilidad` necesita `dia_semana SMALLINT CHECK 1..7` ademas de la ventana de inicio y fin |
| **G15** | `15_ta` muestra PHQ-9 y GAD-7 por paciente a lo largo del tiempo | `test_psicometrico` necesita `id_cita` para asociar cada resultado a su sesion |
| **G16** | `17_ma` opera con dos niveles: OPER 1 (lectura de confirmacion y consumo agregado) y OPER 2 (evolucion psicometrica, notas SOAP y material sensible) | El enum `nivel_permiso ('LECTURA','ESCRITURA','TOTAL')` no modela esto. Reemplazar por `nivel_acceso AS ENUM ('OPER_1','OPER_2')` |

**Total de esquema al terminar la semana 1:** siete bloqueantes (B1 a B7) y dieciseis gaps
(G1 a G16).

---

## 11. Deuda de implementacion del CSS

Diferencias entre lo que el CSS declara y lo que Flutter puede hacer. Resolverlas todas
antes de maquetar evita rehacer pantallas.

| # | Problema | Resolucion |
| :--- | :--- | :--- |
| 1 | `backdrop-filter: blur(12px)` en headers y bottom navs de 6 vistas | `BackdropFilter` con `ImageFilter.blur` en web y iOS, color solido en Android de gama baja. El desenfoque es de los gastos mas caros de GPU |
| 2 | Seis familias tipograficas declaradas | Solo **Literata** e **Inter**. `Arimo`, `Nimbus Sans` y `Liberation Mono` son fallbacks del export, no fuentes reales |
| 3 | Iconos SVG de la familia Feather y Lucide | Paquete `lucide_icons` de Flutter. Los nombres del CSS coinciden exactamente |
| 4 | `vista_8_bat` mide 405 dp y `vista_12_da` mide 443 dp | Normalizar a 390 dp. El ancho lo define el dispositivo, nunca el frame |
| 5 | Todas las rutas `background: url(...)` rotas, incluido el logo repetido en 8 headers | Producir los assets o usar placeholders con iniciales |
| 6 | Posiciones absolutas en un lienzo fijo de 390 px | `LayoutBuilder` con `Column`, `Row` y `Wrap`. Nada de `Stack` absoluto para maquetar |
| 7 | Alturas fijas de hasta 2100 dp | `CustomScrollView` con `SliverAppBar` y `Scaffold.bottomNavigationBar` |
| 8 | El CSS declara un filtro de fondo "minimamente compatible con navegador" | No portar ese aviso. En Flutter no aplica |
| 9 | La vista `17_ma` usa dos fondos distintos en raiz y en contenido | Unificar a `#F4F5F2` |
---

## 12. Estado de implementacion (2026-11-05)

Portal del psicologo en la rama `frontend`:

- Login real con guardia de rol, recuperacion de acceso por correo y 2FA deshabilitado
  con texto honesto.
- Ciclo de vida de la cita operativo: confirmar, completar y cancelar con confirmacion.
- Ficha clinica RF11 en la tabla nueva `nota_clinica` (migracion 18), por cita.
- Centro de notificaciones in-app `18_ce` con alertas, citas de 48 horas y
  seguimiento critico. Sin push ni estado de leida.
- Acciones sin respaldo retiradas: sala virtual, sobre-cupo, agregar franja y contador
  de cupos sociales.

Pendiente de base de datos: aplicar las migraciones 16 (foto de perfil), 17 (agenda
persistente) y 18 (nota clinica) en el SQL Editor. El codigo las maneja con mensajes
de error claros mientras falten.

Fuera de alcance segun la seccion 7.2: Google Calendar y Meet, push reales, tabla
`tarifa` multiple y migracion completa de colores a tokens.
