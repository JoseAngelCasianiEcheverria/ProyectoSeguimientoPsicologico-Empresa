# Design - exports de Figma

Esta carpeta es la **fuente de verdad del diseno**. Sin ella no hay maquetado posible.

## Estado: CONTRATO LISTO - exports crudos pendientes

El contrato de diseno ya esta extraido y versionado en formato legible por codigo.
Lo que falta son los exports crudos de Figma, que deben guardarse aqui sin editarlos.

## Archivos

| Archivo | Que es | Estado |
| :--- | :--- | :--- |
| `design_tokens.json` | Tokens que debe implementar `theme/` | **LISTO** |
| `views.json` | Las 20 vistas, rol, ancho y reparto E1/E2/E3 | **LISTO** |
| `extract_tokens.py` | Verificador del export crudo contra los tokens | **LISTO** |
| `mindjora_views.css` | Export crudo de Dev Mode, sin editar | **FALTA** |
| `mindjora_frames.xml` | Export XML del plugin html.to.design | **FALTA** |
| `assets/` | Logos, avatares, ilustraciones | **FALTA** |

## Como agregar el export crudo

1. En Figma, Dev Mode, inspeccionar los 20 frames y copiar el CSS completo.
2. Guardarlo aqui como `mindjora_views.css`, sin reformatear ni corregir.
3. Correr `python design/extract_tokens.py`.

El script contrasta el export con los tokens y falla si faltan las familias
autorizadas o si quedan rotas las rutas `url(.jpg)` y `url(.png)`. Las familias
que sobran (Arimo, Tinos, Nimbus Sans, Liberation Mono, Plus Jakarta Sans) se
reportan como aviso: se mapearan a Literata o Inter, no se agregan como dependencia.

Los JSON de esta carpeta son la fuente de verdad para maquetar. El CSS crudo es
material de referencia, no una hoja de estilos para portar.

## Por que sigue siendo bloqueante

El contrato ya no se pierde: esta en `design_tokens.json` y `views.json`. Lo que
todavia no existe en disco es el export crudo. Sin el no se puede recuperar la
composicion exacta de cada vista ni producir los assets reales.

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
