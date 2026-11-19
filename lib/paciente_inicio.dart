import 'package:flutter/material.dart';

import 'design_system.dart';
import 'paciente_agenda.dart';
import 'paciente_diario.dart';
import 'paciente_notificaciones.dart';
import 'paciente_perfil.dart';
import 'paciente_sala.dart';
import 'paciente_tests.dart';
import 'widgets.dart';

/// La captura es maqueta: las acciones se conectan cuando exista su flujo.
void _noop() {}

/// Vista 5: Dashboard Principal del Paciente.
///
/// Pantalla de maquetación: el selector de ánimo es lo único que mantiene
/// estado, porque «En calma» viene seleccionado en el dibujo. La navegación
/// inferior, la campana, «Entrar a Sala Virtual», «Detalles de la cita» y la
/// batería psicométrica ya abren su vista; el resto de acciones (tareas y
/// acompañante) todavía no tiene flujo y solo conservan el
/// aspecto del botón.
///
/// El interruptor de sol de la cabecera sí es real: reconstruye el `Theme` de
/// la vista con [AppTheme.dark] o [AppTheme.light], y todas las superficies se
/// resuelven con [PanelTokens].
class PacienteInicioPage extends StatefulWidget {
  const PacienteInicioPage({super.key, this.initialDarkMode = false});

  /// Arranca la vista en modo oscuro. Útil para la revisión visual y para
  /// abrir el panel desde una ruta que ya sabe la preferencia.
  final bool initialDarkMode;

  @override
  State<PacienteInicioPage> createState() => _PacienteInicioPageState();
}

class _PacienteInicioPageState extends State<PacienteInicioPage> {
  /// «En calma» es el ánimo que muestra la captura de diseño.
  static const int _initialMood = 1;

  bool _dark = false;
  int _mood = _initialMood;

  @override
  void initState() {
    super.initState();
    _dark = widget.initialDarkMode;
  }

  void _toggleTheme() => setState(() => _dark = !_dark);

  /// «Agenda» abre el directorio de especialistas, «Diario» el diario emocional y
  /// «Perfil» el perfil del paciente.
  /// «Inicio» es esta misma pantalla:
  /// el toque va, pero la vista no cambia.
  void _openTab(int index) {
    final Widget? page = switch (index) {
      1 => const PacienteAgendaPage(),
      2 => const PacienteDiarioPage(),
      3 => const PacientePerfilPage(),
      _ => null,
    };
    if (page == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  /// «Entrar a Sala Virtual» y «Detalles de la cita» abren la antesala de la
  /// consulta.
  void _openRoom() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PacienteSalaPage()),
    );
  }

  /// La campana de la cabecera abre el centro de notificaciones.
  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PacienteNotificacionesPage(),
      ),
    );
  }

  /// «Batería psicométrica periódica» abre los tests pre-consulta.
  void _openTests() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PacienteTestsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Se resuelve desde el estado, no desde el contexto: este build está por
    // encima del `Theme` que envuelve la pantalla.
    final t = _dark ? PanelTokens.dark() : PanelTokens.light();

    return Theme(
      data: _dark ? AppTheme.dark() : AppTheme.light(),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(t),
                      const SizedBox(height: 20),
                      _buildGreeting(t),
                      const SizedBox(height: 16),
                      _buildMoodPicker(t),
                      const SizedBox(height: 30),
                      _buildAppointment(t),
                      const SizedBox(height: 30),
                      _buildEvaluations(t),
                      const SizedBox(height: 30),
                      _buildTasks(t),
                      const SizedBox(height: 16),
                      _buildCompanion(t),
                    ],
                  ),
                ),
              ),
              PanelBottomNav(
                selectedIndex: 0,
                backgroundColor: t.navBar,
                borderColor: t.cardBorder,
                selectedColor: t.brand,
                idleColor: t.textFaint,
                onTabSelected: _openTab,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Cabecera ----------------------------------------------------------

  Widget _buildHeader(PanelTokens t) {
    return Row(
      children: [
        // La marca es el archivo del proyecto, como en el login y en el
        // directorio de especialistas.
        const BrandLogo(size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'MINDJORA',
                style: TextStyle(
                  color: t.brand,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                'Inicio',
                style: AppText.wordmark.copyWith(
                  color: t.textStrong,
                  fontSize: 18,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
        SquareIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notificaciones',
          onPressed: _openNotifications,
          backgroundColor: t.card,
          foregroundColor: t.textStrong,
          borderColor: t.cardBorder,
          badge: true,
        ),
        const SizedBox(width: 9),
        SquareIconButton(
          icon: Icons.person_outline_rounded,
          tooltip: 'Mi perfil',
          onPressed: _noop,
          backgroundColor: t.card,
          foregroundColor: t.textStrong,
          borderColor: t.cardBorder,
        ),
      ],
    );
  }

  Widget _buildGreeting(PanelTokens t) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, Karen Lucía',
                style: AppText.greeting.copyWith(
                  color: t.textStrong,
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '¿Cómo te sientes en este momento?',
                style: AppText.body.copyWith(fontSize: 14, color: t.textBody),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SquareIconButton(
          icon: _dark ? Icons.nightlight_round : Icons.wb_sunny_outlined,
          tooltip: _dark ? 'Cambiar a modo claro' : 'Cambiar a modo oscuro',
          onPressed: _toggleTheme,
          size: 46,
          backgroundColor: t.accent,
          foregroundColor: t.brand,
          borderColor: t.accentBorder,
        ),
      ],
    );
  }

  // --- Estado de ánimo ----------------------------------------------------

  /// Los cinco niveles dentro de una tarjeta con borde; solo el elegido se
  /// pinta, así que los que no van se quedan sin fondo.
  Widget _buildMoodPicker(PanelTokens t) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: t.cardBorder),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _kMoods.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _MoodChip(
                mood: _kMoods[i],
                selected: i == _mood,
                t: t,
                onTap: () => setState(() => _mood = i),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- Cita programada ----------------------------------------------------

  Widget _buildAppointment(PanelTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelSectionHeading(
          title: 'Cita Programada',
          color: t.textStrong,
          fontSize: 19,
          trailing: const _Pill(
            label: 'En 3 horas',
            dot: true,
          ),
        ),
        const SizedBox(height: 14),
        _PanelCard(
          t: t,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const _InitialsAvatar(initials: 'YC'),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Terapia Individual',
                          style: AppText.wordmark.copyWith(
                            color: t.textStrong,
                            fontSize: 17.5,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Dra. Yani Casiani',
                          style: AppText.body.copyWith(
                            color: t.textStrong,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Psicóloga Clínica • Enfoque TCC',
                          style: AppText.body.copyWith(
                            color: t.textBody,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildAppointmentMeta(t),
              const SizedBox(height: 14),
              PrimaryButton(
                label: 'Entrar a Sala Virtual',
                icon: Icons.videocam_outlined,
                onPressed: _openRoom,
                backgroundColor: t.brandFill,
                minHeight: 52,
              ),
              const SizedBox(height: 10),
              SoftButton(
                label: 'Detalles de la cita',
                icon: Icons.info_outline_rounded,
                onPressed: _openRoom,
                backgroundColor: t.accent,
                foregroundColor: t.textStrong,
                borderColor: t.accentBorder,
                minHeight: 52,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Bloque crema con el horario, la duración y el test de preconsulta.
  Widget _buildAppointmentMeta(PanelTokens t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        border: Border.all(color: t.softBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_available_rounded, size: 18, color: t.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Hoy, 18:30 hrs',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    color: t.textStrong,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '50 min',
                style: AppText.body.copyWith(color: t.textBody, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Icon(Icons.verified_rounded, size: 18, color: t.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Test pre-consulta completado correctamente',
                  style: AppText.body.copyWith(color: t.textBody, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Estado y evaluaciones ---------------------------------------------

  Widget _buildEvaluations(PanelTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelSectionHeading(
          title: 'Estado y Evaluaciones',
          color: t.textStrong,
          fontSize: 19,
          trailing: Text(
            'Septiembre 2026',
            style: AppText.body.copyWith(color: t.textBody, fontSize: 13),
          ),
        ),
        const SizedBox(height: 14),
        _PanelCard(
          t: t,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Metric(
                t: t,
                title: 'Ánimo (PHQ-9)',
                score: '6 / 27',
                badge: 'Leve',
                value: 6,
                total: 27,
                note: 'Reducción favorable de 3 puntos respecto al mes anterior.',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, thickness: 1, color: t.divider),
              ),
              _Metric(
                t: t,
                title: 'Ansiedad (GAD-7)',
                score: '4 / 21',
                badge: 'Mínima',
                value: 4,
                total: 21,
                note: 'Nivel de estabilidad y regulación emocional óptimo.',
              ),
              const SizedBox(height: 14),
              _buildBatteryRow(t),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBatteryRow(PanelTokens t) {
    return Material(
      color: t.soft,
      borderRadius: BorderRadius.circular(AppRadius.soft),
      child: InkWell(
        onTap: _openTests,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.soft),
            border: Border.all(color: t.softBorder),
          ),
          child: Row(
            children: [
              Icon(Icons.fact_check_outlined, size: 19, color: t.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Batería psicométrica periódica',
                  style: AppText.body.copyWith(
                    color: t.textStrong,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Pill(label: 'En 4 días', t: t),
            ],
          ),
        ),
      ),
    );
  }

  // --- Tareas terapéuticas ----------------------------------------------

  Widget _buildTasks(PanelTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelSectionHeading(
          title: 'Tareas Terapéuticas de Hoy',
          color: t.textStrong,
          fontSize: 19,
          trailing: Text(
            '1 de 2 listas',
            style: AppText.body.copyWith(color: t.textBody, fontSize: 13),
          ),
        ),
        const SizedBox(height: 14),
        _TaskCard(
          t: t,
          done: true,
          title: 'Respiración diafrágmica',
          subtitle: 'Completado • 5 min',
          trailing: Icon(Icons.done_all_rounded, size: 19, color: t.brand),
        ),
        const SizedBox(height: 12),
        _TaskCard(
          t: t,
          done: false,
          title: 'Registro de pensamiento',
          subtitle: 'Técnica ABC de reestructuración',
          trailing: SoftButton(
            label: 'Realizar',
            onPressed: _noop,
            backgroundColor: t.soft,
            foregroundColor: t.brand,
            borderColor: t.softBorder,
            minWidth: 0,
            minHeight: 38,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            fontSize: 13,
            trailing: const Icon(Icons.arrow_forward_rounded, size: 17),
          ),
        ),
      ],
    );
  }

  // --- Acompañante vinculado ---------------------------------------------

  Widget _buildCompanion(PanelTokens t) {
    return _PanelCard(
      t: t,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: t.accent,
              borderRadius: BorderRadius.circular(AppRadius.soft),
              border: Border.all(color: t.accentBorder),
            ),
            child: Icon(
              Icons.person_add_alt_1_rounded,
              size: 22,
              color: t.brand,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // `Wrap` y no `Row`: si el título y la píldora no caben en una
                // sola línea, la píldora baja en vez de recortar el título.
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Acompañante Vinculado',
                      style: AppText.body.copyWith(
                        color: t.textStrong,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _Pill(label: 'ACTIVO', t: t),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Oscar Flerez (Acompañante / Padre) • Acceso a red de '
                  'asistencia y alertas de bienestar.',
                  style: AppText.body.copyWith(
                    color: t.textBody,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SquareIconButton(
            icon: Icons.tune_rounded,
            tooltip: 'Configurar acompañante',
            onPressed: _noop,
            backgroundColor: t.card,
            foregroundColor: t.brand,
            borderColor: t.softBorder,
          ),
        ],
      ),
    );
  }
}

// --- Estados de ánimo -----------------------------------------------------

/// Los cinco niveles del selector. El emoji va por orden de mejor a peor,
/// como en la escala de Material.
const List<({String label, String emoji})> _kMoods = [
  (label: 'Radiante', emoji: '😄'),
  (label: 'En calma', emoji: '🙂'),
  (label: 'Neutral', emoji: '😐'),
  (label: 'Sobrecarga', emoji: '😣'),
  (label: 'Inquietud', emoji: '😰'),
];

class _MoodChip extends StatelessWidget {
  const _MoodChip({
    required this.mood,
    required this.selected,
    required this.t,
    required this.onTap,
  });

  final ({String label, String emoji}) mood;
  final bool selected;
  final PanelTokens t;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? t.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.soft),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.soft),
            border: Border.all(
              color: selected ? t.accentBorder : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(mood.emoji, style: const TextStyle(fontSize: 19)),
              const SizedBox(height: 6),
              Text(
                mood.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  color: selected ? t.textStrong : t.textBody,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Piezas de la pantalla ------------------------------------------------

/// Tarjeta crema con borde: bloque base de la cita, las evaluaciones,
/// las tareas y el acompañante.
class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.t, required this.child});

  final PanelTokens t;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: t.cardBorder),
      ),
      child: child,
    );
  }
}

/// Píldora de estado: «En 3 horas», «Leve», «En 4 días», «ACTIVO».
///
/// `background` y `borderColor` permiten pintar el nivel de la evaluación con
/// el verde de acento y dejar el resto con el crema de las píldoras neutras.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    this.t,
    this.dot = false,
    this.background,
    this.borderColor,
  });

  final String label;
  final PanelTokens? t;
  final bool dot;
  final Color? background;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = t ?? PanelTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? tokens.badge,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? tokens.badgeBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: tokens.brand,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: AppText.body.copyWith(
              color: tokens.badgeText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Una fila de evaluación: nombre, puntuación, nivel, barra y comentario.
class _Metric extends StatelessWidget {
  const _Metric({
    required this.t,
    required this.title,
    required this.score,
    required this.badge,
    required this.value,
    required this.total,
    required this.note,
  });

  final PanelTokens t;
  final String title;
  final String score;
  final String badge;
  final int value;
  final int total;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: t.brand, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  color: t.textStrong,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              score,
              style: AppText.body.copyWith(
                color: t.textStrong,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 10),
            _Pill(
              label: badge,
              t: t,
              background: t.accent,
              borderColor: t.accentBorder,
            ),
          ],
        ),
        const SizedBox(height: 11),
        _ProgressBar(t: t, value: value, total: total),
        const SizedBox(height: 10),
        Text(
          note,
          style: AppText.body.copyWith(color: t.textBody, fontSize: 13),
        ),
      ],
    );
  }
}

/// Barra de progreso de un cuestionario: PHQ-9 sobre 27, GAD-7 sobre 21.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.t, required this.value, required this.total});

  final PanelTokens t;
  final int value;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Container(color: t.track),
                Container(
                  width: constraints.maxWidth * ratio,
                  decoration: BoxDecoration(
                    color: t.trackFill,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(4),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Fila de tarea terapéutica: completada con tachado, o pendiente con su
/// botón «Realizar».
class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.t,
    required this.done,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final PanelTokens t;
  final bool done;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final titleColor = done ? t.textFaint : t.textStrong;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: t.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: done ? t.accent : t.soft,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: done ? t.accentBorder : t.softBorder),
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.edit_note_rounded,
              size: 20,
              color: t.brand,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    color: titleColor,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationColor: t.textFaint,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    color: done ? t.textFaint : t.textBody,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );
  }
}

/// Foto de la profesional. La captura trae una imagen que el proyecto todavía
/// no tiene, así que se resuelve con sus iniciales hasta que llegue el asset.
class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    final t = PanelTokens.of(context);
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: t.accent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.accentBorder),
      ),
      child: Center(
        child: Text(
          initials,
          style: AppText.wordmark.copyWith(
            color: t.textStrong,
            fontSize: 19,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}