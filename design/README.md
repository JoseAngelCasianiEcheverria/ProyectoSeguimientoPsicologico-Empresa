# Design - exports de Figma

Esta carpeta es la **fuente de verdad del diseno**. Sin ella no hay maquetado posible.

## Estado: VACIO - requiere export manual

Los exports de Figma **no estan versionados todavia**. Hay que pegarlos aqui antes de
empezar la semana 1.

## Archivos que deben estar aqui

| Archivo | Origen en Figma | Estado |
| :--- | :--- | :--- |
| `mindjora_views.css` | Dev Mode, inspectar cada frame | **FALTA** |
| `mindjora_frames.xml` | Plugin html.to.design, export XML | **FALTA** |
| `assets/` | Logos, avatares, ilustraciones | **FALTA** |

## Por que este paso es bloqueante

Los exports se compartieron por chat. No existen en disco. Si se pierde la sesion, se
pierde el diseno completo de las 20 vistas y no hay forma de recuperarlo.

## Manifiesto de las 20 vistas

Identificadores confirmados contra el XML y los nombres reales contra el CSS.

| ID | Nombre de la vista | Rol | Ancho |
| :--- | :--- | :--- | :--- |
| `1a_lo` | Login Paciente | Paciente | 390 |
| `1b_lo` | Login Psicologo | Psicologo | 390 |
| `1c_lo` | Login Empresa | Empresa | 390 |
| `2_reg` | Registro de Paciente con acompanante opcional | Paciente | 390 |
| `3_reg` | Registro de Psicologo | Psicologo | 390 |
| `4_alt` | Alta de Empresa | Empresa | 390 |
| `5_das` | Dashboard Principal del Paciente | Paciente | 390 |
| `6_cat` | Catalogo de Psicologos y Reserva | Paciente | 390 |
| `7_pas` | Pasarela de Pago y Confirmacion | Paciente | 390 |
| `8_bat` | Bateria de Tests Pre-consulta | Paciente | **405** |
| `9_sal` | Sala de Videollamada y Detalle | Paciente | 390 |
| `10_se` | Seguimiento Diario de Animo y Tareas | Paciente | 390 |
| `12_da` | Dashboard y Agenda del Especialista | Psicologo | **443** |
| `13_co` | Configuracion de Disponibilidad y Tarifas | Psicologo | 390 |
| `15_ta` | Tablero de Evolucion y Alertas Tempranas | Psicologo | 390 |
| `16_pa` | Panel de Empresa y Licencias | Empresa | 390 |
| `17_ma` | Matriz de Permisos y Gobernanza | Administrador | 390 |
| `18_ce` | Centro de Notificaciones y Alertas Push | Psicologo | 390 |
| `19_po` | Portal Restringido del Acompanante | Acompanante | 390 |
| `11` | Ficha Clinica del Paciente | Psicologo | 390 |

## Anomalias detectadas en el export

1. **`vista_14` no existe.** La numeracion salta de 13 a 15. El total sigue siendo 20
   porque hay tres variantes de login en lugar de una.
2. **`vista_8_bat` mide 405 dp** y su propio CSS mezcla 405 y 390. Normalizar a 390.
3. **`vista_12_da` mide 443 dp**, y su header y su bottom nav tambien. Normalizar a 390.
4. **`vista_17_ma` usa `#F9FAF7` en la raiz y `#F4F5F2` en el contenido**, al reves que
   las otras 19. Unificar.
5. **Todas las rutas `background: url(.jpg)` y `url(.png)` estan rotas**, incluidos los
   avatares de prueba y el logo de Mindjora que se repite en 8 headers. Hay que producir
   los assets o usar placeholders con iniciales.
6. **Las alturas son fijas y llegan hasta 2100 dp.** El CSS ya resuelve esto con
   `overflow-y: scroll` y `padding-bottom` para el nav. En Flutter corresponde a
   `CustomScrollView` con `Scaffold.bottomNavigationBar`.

## Donde queda documentado el resto

- Sistema de diseno, paleta, tipografia, componentes: seccion 9 de `PLAN_DE_EJECUCION.md`
- Gaps de base de datos que destapa el CSS: seccion 10
- Deuda tecnica del CSS y como resolverla en Flutter: seccion 11
