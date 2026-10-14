#!/usr/bin/env python3
"""Genera el backlog de ClickUp en CSV, agrupado por lista.

Uso:
    python tools/gen_clickup_csv.py

Salida:
    docs/clickup_backlog.csv

El CSV usa las columnas que ClickUp reconoce al importar:
Name, Description, Status, Priority, Tags, Due Date.

Las fechas de vencimiento se calculan desde la fecha de inicio de la semana 1,
de modo que reejecutar el script despues de mover el calendario no obliga a
corregir timestamps a mano.
"""

from __future__ import annotations

import csv
import datetime as dt
import pathlib

# --- Configuracion del calendario -------------------------------------------

WEEK_ONE_START = dt.date(2026, 10, 19)  # lunes de la semana 1
WEEK_COUNT = 4

WEEK_LABELS = {
    1: "S1",
    2: "S2",
    3: "S3",
    4: "S4",
}

# ClickUp: 1 urgent, 2 high, 3 normal, 4 low
PRIORITY = {
    "P1": 1,
    "P2": 2,
    "P3": 3,
}

DEFAULT_STATUS = "to do"

# --- Definicion de tareas ----------------------------------------------------
# (lista, nombre, descripcion, prioridad, semana, etiqueta)

TASKS: list[tuple[str, str, str, str, int, str]] = [
    # ---------------------------------------------------------------- 00
    (
        "00 - Fundamentos",
        "\U0001F3D7️ Exponer el diseno: exportar CSS y XML de Figma a design/",
        "Los exports de Figma existen solo en una conversacion de chat. Copiar el CSS y el XML a design/ y commitear. Es la accion previa que bloquea todo el maquetado. Ver design/README.md.",
        "P1", 1, "bloqueante",
    ),
    (
        "00 - Fundamentos",
        "\U0001F3A8 Sistema de diseno: tokens de color, tipografia, espaciado, radios y sombras",
        "Extraer los tokens de la seccion 9 del PLAN_DE_EJECUCION.md a theme/. Dos familias unicamente: Literata e Inter. Cumplir con esta tarea antes de que las ramas de feature empiecen.",
        "P1", 1, "design-system",
    ),
    (
        "00 - Fundamentos",
        "\U0001F3A8 Componentes base: Card, SectionHeader, Divider, AppInput, AppSelect, Toggle, Radio",
        "Contenedores y formularios. Medidas exactas en la seccion 9.5 del plan.",
        "P1", 1, "design-system",
    ),
    (
        "00 - Fundamentos",
        "\U0001F3A8 Componentes base: botones, Chip, AppHeader, BottomNav, AppScaffold",
        "Acciones y navegacion. Resolver el uso de BackdropFilter: solo en web e iOS, color solido en Android.",
        "P1", 1, "design-system",
    ),
    (
        "00 - Fundamentos",
        "\U0001F3A8 Componentes base: ProgressBar, graficas, ListTile, Badge, Avatar, Modal, Toast, estados vacios",
        "Datos y composicion. Dejar placeholders con iniciales donde el export tiene imagenes rotas.",
        "P2", 1, "design-system",
    ),
    (
        "00 - Fundamentos",
        "\U0001F6F1 Migrar a go_router con guards por rol",
        "La navegacion actual es un switch sobre un int. Con 20 vistas se rompe. Cinco roles: paciente, psicologo, empresa, acompanante y administrador.",
        "P1", 1, "arquitectura",
    ),
    (
        "00 - Fundamentos",
        "\U0001F6F1 Riverpod: providers base y capa de dominio",
        "Sin codigo generado. Nada de build_runner, freezed ni json_serializable.",
        "P1", 1, "arquitectura",
    ),
    (
        "00 - Fundamentos",
        "\U0001F6F1 Modelos de dominio a mano con fromJson y copyWith",
        "Inmutables. Cubrir los gaps G9 a G16: tarifa con vigencia, emocion, trigger, progreso de tarea, nivel de animo 0 a 100.",
        "P1", 1, "arquitectura",
    ),
    (
        "00 - Fundamentos",
        "\U0001F6E0 Eliminar la duplicacion de _PrivacyNotice y _DashedBorderPainter",
        "Estan duplicados entre main.dart y register_screen.dart con constantes de color repetidas bajo nombres distintos.",
        "P2", 1, "deuda-tecnica",
    ),
    (
        "00 - Fundamentos",
        "\U0001F6E0 Personalizar analysis_options.yaml y dejar flutter analyze sin errores",
        "La plantilla de flutter create tiene linter.rules vacio.",
        "P2", 1, "deuda-tecnica",
    ),
    (
        "00 - Fundamentos",
        "\U0001F4E6 Anadir lucide_icons y resolver el problema de fuentes",
        "El CSS declara seis familias. Arimo, Nimbus Sans y Liberation Mono son fallbacks del export, no fuentes reales.",
        "P2", 1, "dependencias",
    ),
    (
        "00 - Fundamentos",
        "\U0001F9EA Tests unitarios de la capa de dominio",
        "Arrancan en la semana 1. Sin ellos la cobertura del 80% es inalcanzable.",
        "P2", 1, "calidad",
    ),
    # ---------------------------------------------------------------- 01
    (
        "01 - Backend",
        "\U0001F41B B1: Corregir VARCHART por VARCHAR en la tabla paciente",
        "Error de sintaxis. Tal como esta, el esquema no se ejecuta.",
        "P1", 1, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B Migrar usuario a auth.users: eliminar password y pasar id a uuid",
        "En Supabase las contrasenas viven en auth.users. Guardar hash propio elimina el reset de contrasena, la verificacion por correo y el segundo factor.",
        "P1", 1, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B B7 y G8: anadir empresa.codigo VARCHAR(20) UNIQUE NOT NULL con funcion de generacion",
        "El login de Empresa usa codigos como CL-84920194-K o ENT-042. Sin esta columna no existe login de empresa. Es el bloqueante que impide arrancar el producto.",
        "P1", 1, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B B6: anadir paciente.id_empresa con su llave foranea",
        "Sin esto no se sabe que licencia cubre la sesion y RF14 queda imposible.",
        "P1", 1, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B B3: redisenar la tabla permiso por actor, recurso, ambito y estado",
        "La tabla actual exige psicologo y paciente simultaneos, lo que impide filas de Empresa, de Paciente hacia Acompanante y de Administrador. Ademas el UNIQUE por par impide tener lectura y escritura sobre el mismo par. Ver seccion 3.2 del plan.",
        "P1", 1, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B B4: anadir FK de acompanante a usuario",
        "RF15 exige que el acompanante inicie sesion. Hoy solo se guardan nombre, telefono y correo como contacto suelto.",
        "P1", 1, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B B5: crear la entidad licencia y sus movimientos, y anadir metodo_pago a pago",
        "RF06 pide deduccion de una licencia activa. Ademas pago.id_cita UNIQUE impide reintentar tras un reembolso.",
        "P1", 2, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B G1: crear la tabla nota_clinica con N notas por paciente",
        " diagnostico es 1 a 1 con cita. Un paciente tiene N sesiones y hoy solo se puede escribir una nota por sesion. Es el soporte de RF11.",
        "P1", 1, "clinico",
    ),
    (
        "01 - Backend",
        "\U0001F41B G2: test_psicometrico con preguntas, items, opciones y respuestas sembradas de PHQ-9 y GAD-7",
        "Hoy solo tiene nombre y descripcion, asi que no se puede renderizar un test desde la base de datos.",
        "P1", 1, "clinico",
    ),
    (
        "01 - Backend",
        "\U0001F41B G3 y G4: seguimiento_diario con UNIQUE por paciente y fecha, y nivel_animo de 0 a 100",
        "La regla de 3 dias consecutivos es incomputable si el paciente puede registrar cinco veces el mismo dia. La escala pasa de 1 a 10 a 0 a 100 porque la vista 10_se usa un selector continuo. Ver G13.",
        "P1", 1, "clinico",
    ),
    (
        "01 - Backend",
        "\U0001F41B G11 y G12: tablas emocion y trigger, y progreso de tarea de 0 a 100",
        "La vista 10_se tiene tags de emociones y desencadenantes, y una barra de ajuste emocional al 32%. El progreso no cabe en un booleano completada.",
        "P2", 1, "clinico",
    ),
    (
        "01 - Backend",
        "\U0001F41B G5: crear la bitacora de auditoria con actor, recurso y timestamp",
        "El caso de uso CU04 lo pide de forma literal.",
        "P2", 2, "seguridad",
    ),
    (
        "01 - Backend",
        "\U0001F41B G10: tabla tarifa con vigencia, sustituyendo tarifa_base",
        "La vista 13_co muestra tres tarifas simultaneas: particular 40 USD, red corporativa 35 USD y social.",
        "P2", 2, "esquema",
    ),
    (
        "01 - Backend",
        "\U0001F41B B2: indice unico parcial sobre cita y funcion SECURITY DEFINER reservar_slot()",
        "La agenda es la ruta critica del producto. El patron check-then-insert desde Flutter esta prohibido. Disponibilidad usa ventanas de 2 horas pero la interfaz indica 50 minutos: hay que revisar la granularidad.",
        "P1", 2, "bloqueante",
    ),
    (
        "01 - Backend",
        "\U0001F41B G6, G9 y G14: cita.modalidad, psicologo.buffer_minutos y disponibilidad.dia_semana",
        "La vista 12_da ofrece selector de buffer de 50, 60 o 90 minutos y franjas por dia de la semana.",
        "P1", 2, "esquema",
    ),
    (
        "01 - Backend",
        "\U0001F41B G7: alerta con severidad, estado y psicologo nullable para escalar a administrador",
        "Sin severidad ni estado no hay guarda anti-spam y la alerta dispara cada dia. El id_psicologo NOT NULL impide el escenario de escalada.",
        "P1", 2, "clinico",
    ),
    (
        "01 - Backend",
        "\U0001F41B G16: reemplazar el enum nivel_permiso por nivel_acceso con OPER_1 y OPER_2",
        "La vista 17_ma opera con dos niveles que el modelo LECTURA, ESCRITURA, TOTAL no representa.",
        "P1", 2, "seguridad",
    ),
    (
        "01 - Backend",
        "\U0001F6E1 RLS de invariantes duros: la Empresa nunca accede a nota_clinica, diagnostico ni prediagnostico",
        "Se codifica en la base de datos, no en la interfaz. Es el requisito de CP-02.",
        "P1", 2, "seguridad",
    ),
    (
        "01 - Backend",
        "\U0001F6E1 RLS dinamicas sobre la tabla permiso",
        "Debe resolver en menos de 100 milisegundos, que es RNF01. Las politicas que consultan una tabla por fila son lentas y fragiles.",
        "P1", 2, "seguridad",
    ),
    (
        "01 - Backend",
        "\U0001F527 Trigger PL/pgSQL de RF13 con guarda anti-spam",
        "AFTER INSERT sobre seguimiento_diario. Animo muy bajo 3 dias seguidos o caida de 40% contra la media de 7 dias. No volver a disparar si ya existe una alerta abierta del mismo tipo.",
        "P1", 3, "clinico",
    ),
    (
        "01 - Backend",
        "\U0001F4E1 Publicar los cambios con Supabase Realtime",
        "Las alertas del vista 18_ce llegan en vivo por este canal.",
        "P2", 3, "infraestructura",
    ),
    (
        "01 - Backend",
        "\U0001F331 Seed con 14 dias de historial retroactivo de animo",
        "Sin historial sembrado no se puede demostrar la alerta de 3 dias ni el caso CP-03.",
        "P2", 3, "calidad",
    ),
    (
        "01 - Backend",
        "\U0001F4B3 RF17: tablas de suscripcion y facturacion B2B",
        "Alcance añadido el 2026-10-14. Si no se decide proveedor, se limita al estado interno persistido sin emision de documentos.",
        "P2", 4, "facturacion",
    ),
    # ---------------------------------------------------------------- 02
    (
        "02 - Frontend Paciente",
        "\U0001F464 Vista 1a_lo: Login de Paciente",
        "Ancho 390. Corresponde a la rama frontend-paciente.",
        "P1", 1, "frontend-paciente",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F465 Vista 2_reg: Registro de Paciente con acompanante opcional",
        "RF03 y RF15. El acompanante es opcional, con nombre, documento, correo y parentesco, y su confirmacion llega al centro de notificaciones.",
        "P1", 2, "frontend-paciente",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F4CA Vista 5_das: Dashboard Principal del Paciente",
        "RF12. La tabla de seguimiento del 100% es hoy texto fijo: hay que convertirla en un calculo real.",
        "P2", 2, "frontend-paciente",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F4C5 Vista 6_cat: Catalogo de Psicologos y Reserva",
        "RF05. Se selecciona profesional, modalidad y disponibilidad.",
        "P1", 2, "frontend-paciente",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F4B3 Vista 7_pas: Pasarela de Pago y Confirmacion",
        "RF06 y RF09. La licencia de empresa se descuenta de forma atomica. El pago directo queda simulado con bandera en base de datos.",
        "P1", 2, "frontend-paciente",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F9EA Vista 8_bat: Bateria de Tests Pre-consulta",
        "RF08 y RF09. Corregir el ancho del export: esta vista mide 405 dp y hay que normalizarla a 390.",
        "P1", 2, "frontend-paciente",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F512 Bloquear el acceso a la llamada si los tests son de hace menos de 2 horas",
        "RF09. Es una regla de negocio y va en la base de datos, no solo en la interfaz.",
        "P1", 2, "regla-negocio",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F4D3 Vista 10_se: Seguimiento Diario de Animo y Tareas",
        "RF12. Selector de energia de 0 a 100, tags de emociones y desencadenantes, y barra de ajuste emocional con progreso real.",
        "P1", 3, "frontend-paciente",
    ),
    (
        "02 - Frontend Paciente",
        "\U0001F4F9 Vista 9_sal: Sala de Videollamada y Detalle",
        "Antesala con verificaciones de dispositivo y enlace externo. No es videollamada embebida. Primer candidato a sacrificio.",
        "P3", 3, "frontend-paciente",
    ),
    # ---------------------------------------------------------------- 03
    (
        "03 - Frontend Psicologo",
        "\U0001F9D1\u200D\U0001F91E Vista 1b_lo: Login de Psicologo",
        "Corresponde a la rama frontend-psicologo.",
        "P1", 2, "frontend-psicologo",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F9D1\u200D\U0001F4BB Vista 3_reg: Registro de Psicologo",
        "RF02. El campo de codigo de empresa es hoy decorativo: el boton Validar solo muestra un SnackBar. Hay que conectarlo a la consulta real.",
        "P1", 2, "frontend-psicologo",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F4C5 Vista 12_da: Dashboard y Agenda del Especialista",
        "RF05. Corregir el ancho del export: esta vista mide 443 dp, incluido su header y su bottom nav.",
        "P1", 3, "frontend-psicologo",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F550 Vista 13_co: Configuracion de Disponibilidad y Tarifas",
        "RF05. Selector de buffer de 50, 60 o 90 minutos y las tres tarifas por vigencia. Necesita la tabla tarifa de G10.",
        "P2", 3, "frontend-psicologo",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F3E5 Vista 11: Ficha Clinica del Paciente",
        "RF11. Es un menu de cuatro opciones. La de gestion y documentacion abre la ruta secundaria de RF11.",
        "P1", 3, "frontend-psicologo",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F4DD Ruta secundaria de RF11: notas clinicas, diagnostico definitivo y plan terapeutico",
        "Sin esto la plataforma no opera, segun el documento de requerimientos. Reutiliza los inputs y cards del sistema de diseno, no es un frame nuevo de Figma.",
        "P1", 3, "clinico",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F9EC Banding deterministico de PHQ-9 y GAD-7, con el item 9 como alerta critica",
        "HU08 es Could Have, la IA queda fuera de alcance. El item 9 del PHQ-9 mayor que cero indica riesgo y dispara alerta critica.",
        "P1", 3, "clinico",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F6A8 Vista 15_ta: Tablero de Evolucion y Alertas Tempranas",
        "RF13. No se sacrifica: es la vista mas critica del producto segun los requerimientos.",
        "P1", 4, "frontend-psicologo",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F4E2 Vista 18_ce: Centro de Notificaciones y Alertas Push",
        "RF13. Llega por Realtime mas correo. Los textos legales de HIPAA y GDPR del diseno son placeholder y no se publican sin revision legal.",
        "P2", 4, "frontend-psicologo",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F517 RF16: sincronizacion bidireccional con Google Calendar",
        "Alcance anadido el 2026-10-14. OAuth 2.0, tokens cifrados y resolucion de conflictos. Bloqueada por las credenciales de Google Cloud.",
        "P1", 3, "integracion",
    ),
    (
        "03 - Frontend Psicologo",
        "\U0001F517 Enlace de reunion con Google Meet",
        "RF17. El nombre Serena Meet del diseno es un placeholder. No es videollamada embebida: es un enlace externo.",
        "P2", 3, "integracion",
    ),
    # ---------------------------------------------------------------- 04
    (
        "04 - Frontend Empresa",
        "\U0001F3E2 Vista 1c_lo: Login de Empresa por codigo",
        "El login acepta codigos como CL-84920194-K o ENT-042 en vez de correo. Depende del bloqueante B7.",
        "P1", 2, "frontend-empresa",
    ),
    (
        "04 - Frontend Empresa",
        "\U0001F3E2 Vista 4_alt: Alta de Empresa",
        "RF01 y HU01. Genera el codigo de empresa con el formato EMP-SALUD-2025.",
        "P1", 2, "frontend-empresa",
    ),
    (
        "04 - Frontend Empresa",
        "\U0001F510 Vista 17_ma: Matriz de Permisos y Gobernanza",
        "RF04. No se sacrifica: es el proceso mas critico segun los requerimientos.",
        "P1", 3, "frontend-empresa",
    ),
    (
        "04 - Frontend Empresa",
        "\U0001F512 Impedir en la interfaz asignar a Empresa acceso a datos clinicos",
        "Coherente con CP-02. El diseno ya lo resuelve mostrando los recursos en arcilla desaturado y sin toggle. La base de datos lo vuelve incontestable.",
        "P1", 3, "seguridad",
    ),
    (
        "04 - Frontend Empresa",
        "\U0001F4CA Vista 16_pa: Panel de Empresa y Licencias",
        "RF14. Reporte consolidado sin revelar nombres ni diagnosticos. Solo conteos agregados.",
        "P2", 3, "frontend-empresa",
    ),
    (
        "04 - Frontend Empresa",
        "\U0001F91D Vista 19_po: Portal Restringido del Acompanante",
        "RF15. Solo resumen de cumplimiento de tareas, nunca la historia clinica. Segundo candidato a sacrificio.",
        "P2", 4, "frontend-empresa",
    ),
    (
        "04 - Frontend Empresa",
        "\U0001F4B3 RF17: estado de suscripcion y facturacion B2B en la vista de empresa",
        "Alcance anadido el 2026-10-14. Requiere decidir el proveedor de facturacion.",
        "P2", 4, "facturacion",
    ),
    # ---------------------------------------------------------------- 05
    (
        "05 - Cierre y Despliegue",
        "\U0001F527 Resolver el boton Validar decorativo del codigo de empresa",
        "Hoy solo muestra un SnackBar. Debe consultar si el codigo existe y vincular al psicologo con rol empresarial, que es el caso CP-01.",
        "P2", 2, "deuda-tecnica",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F3A8 Pulido responsive de las 20 vistas a 390 dp",
        "Verificar que nada dependa del ancho fijo del lienzo de Figma.",
        "P2", 4, "calidad",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F9EA Cobertura de tests igual o superior al 80%",
        "Los tests de dominio arrancan en la semana 1 para que esto sea alcanzable.",
        "P1", 4, "calidad",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F9EA Caso CP-01: asociar un psicologo a una empresa con codigo valido",
        "Verificar en base de datos que queda correctamente asociado con rol empresarial.",
        "P1", 4, "calidad",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F9EA Caso CP-02: lectura de historia clinica desde el rol Empresa devuelve 403",
        "Simular la peticion y verificar que la matriz la rechaza. Prueba del requisito de seguridad.",
        "P1", 4, "calidad",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F9EA Caso CP-03: 3 dias seguidos de animo Muy Bajo generan alerta en menos de 5 segundos",
        "Depende del seed con historial retroactivo y del trigger PL/pgSQL.",
        "P1", 4, "calidad",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F50D Auditoria completa de permisos",
        "Revisar que ninguna politica conceda a la Empresa acceso a dato clinico por una via indirecta.",
        "P1", 4, "seguridad",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F680 Despliegue de Supabase en produccion",
        "Migraciones, RLS y seeds aplicados en el proyecto real.",
        "P1", 4, "infraestructura",
    ),
    (
        "05 - Cierre y Despliegue",
        "\U0001F680 Build web y APK, seeds finales, README y demo",
        "Entregable de cierre del proyecto.",
        "P1", 4, "infraestructura",
    ),
    # ---------------------------------------------------------------- 06
    (
        "06 - Bloqueos",
        "\U0001F6D1 Agregar al companero como colaborador del repositorio",
        "Debe ocurrir antes de que intente clonar.",
        "P1", 1, "bloqueante",
    ),
    (
        "06 - Bloqueos",
        "\U0001F511 Corregir la API key del servidor MCP de ClickUp",
        "La key nueva es rechazada con Unauthorized Invalid API key. La credencial no esta en ningun archivo de configuracion local, hay que actualizarla donde se aprovisiono y reiniciar el servidor MCP.",
        "P1", 1, "bloqueante",
    ),
    (
        "06 - Bloqueos",
        "\U0001F510 Conseguir credenciales OAuth de Google Cloud con la API Calendar habilitada",
        "Bloquea RF16. Tambien hace falta un subdominio de redirect URI registrado.",
        "P1", 3, "bloqueante",
    ),
    (
        "06 - Bloqueos",
        "\U0001F4B3 Decidir el proveedor de facturacion B2B",
        "Bloquea la parte emisible de RF17. Si no se decide a tiempo, la facturacion queda como estado interno persistido.",
        "P2", 3, "bloqueante",
    ),
    (
        "06 - Bloqueos",
        "\u2696\uFE0F Revision legal de los textos de Ley 20.584, HIPAA y GDPR",
        "Las vistas 17_ma y 18_ce los declaran como placeholder. Publicarlos sin revision es exposicion legal real.",
        "P1", 4, "legal",
    ),
]


def due_date_ms(week: int) -> int:
    """Vencimiento: el domingo de la semana indicada, a las 23:59 hora local."""
    end_of_week = WEEK_ONE_START + dt.timedelta(weeks=week) - dt.timedelta(days=1)
    stamp = dt.datetime.combine(end_of_week, dt.time(23, 59))
    return int(stamp.timestamp() * 1000)


def main() -> None:
    root = pathlib.Path(__file__).resolve().parent.parent
    out = root / "docs" / "clickup_backlog.csv"
    out.parent.mkdir(parents=True, exist_ok=True)

    with out.open("w", newline="", encoding="utf-8-sig") as fh:
        writer = csv.writer(fh)
        writer.writerow(["Name", "Description", "Status", "Priority", "Tags", "Due Date", "List"])
        for list_name, name, desc, prio, week, tag in TASKS:
            writer.writerow([
                name,
                desc,
                DEFAULT_STATUS,
                PRIORITY[prio],
                tag,
                due_date_ms(week),
                list_name,
            ])

    counts: dict[str, int] = {}
    for list_name, *_ in TASKS:
        counts[list_name] = counts.get(list_name, 0) + 1

    print(f"Generado: {out}")
    print(f"Total de tareas: {len(TASKS)}")
    for list_name in sorted(counts):
        print(f"  {list_name}: {counts[list_name]}")


if __name__ == "__main__":
    main()
