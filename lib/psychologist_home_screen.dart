import 'package:flutter/material.dart';
import 'package:mindjora_clinica/psychologist_alerts_screen.dart';
import 'package:mindjora_clinica/psychologist_practice_settings_screen.dart';

const _page = Color(0xFFF8F9F6);
const _ink = Color(0xFF202A2A);
const _muted = Color(0xFF506676);
const _line = Color(0xFFD2D8D2);
const _blue = Color(0xFF405E78);
const _green = Color(0xFF356B5D);
const _greenSoft = Color(0xFFEAF1ED);
const _rust = Color(0xFF9A614E);
const _rustSoft = Color(0xFFF5EFEC);

class PsychologistHomeScreen extends StatefulWidget {
  const PsychologistHomeScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<PsychologistHomeScreen> createState() => _PsychologistHomeScreenState();
}

class _PsychologistHomeScreenState extends State<PsychologistHomeScreen> {
  int _selectedDayOffset = 0;
  static const _weekdayNames = [
    'LUN',
    'MAR',
    'MIÉ',
    'JUE',
    'VIE',
    'SÁB',
    'DOM',
  ];

  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _ink,
        ),
      );
  }

  void _openPracticeSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PsychologistPracticeSettingsScreen(),
      ),
    );
  }

  void _openAlerts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PsychologistAlertsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProfileHeader(),
                  const SizedBox(height: 16),
                  _buildDateSelector(),
                  const SizedBox(height: 14),
                  _buildSummaryCards(),
                  const SizedBox(height: 22),
                  _SectionHeading(
                    title: 'PRÓXIMA CONSULTA INMEDIATA',
                    icon: Icons.square_rounded,
                    trailing: _Tag(
                      label: _selectedDayOffset == 0
                          ? 'En 30 min'
                          : 'Agenda del día',
                      foreground: _blue,
                      background: const Color(0xFFE7ECEF),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildNextAppointment(),
                  const SizedBox(height: 22),
                  _SectionHeading(
                    title: _selectedDayOffset == 0
                        ? 'Agenda de Hoy'
                        : 'Agenda del ${_weekdayNames[(_today.weekday - 1 + _selectedDayOffset) % 7].toLowerCase()}',
                    trailing: Text(
                      _selectedDayOffset == 0
                          ? '3 pacientes restantes'
                          : '1 paciente',
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                    serif: true,
                  ),
                  const SizedBox(height: 10),
                  _buildAgenda(),
                  const SizedBox(height: 22),
                  _SectionHeading(
                    title: 'Alertas Clínicas Recientes',
                    trailing: const _Tag(
                      label: '1 Activa',
                      foreground: _rust,
                      background: _rustSoft,
                    ),
                    serif: true,
                  ),
                  const SizedBox(height: 10),
                  _buildRecentAlert(),
                  const SizedBox(height: 18),
                  _buildAvailabilityCard(),
                  const SizedBox(height: 18),
                  const _ConfidentialityNotice(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Row(
      children: [
        const _Avatar(initials: 'YC', background: Color(0xFFE7EAE5), size: 54),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 7,
                children: [
                  Text(
                    'Dra. Yani Casiani',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 22,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'serif',
                    ),
                  ),
                  Icon(Icons.verified_rounded, color: _green, size: 18),
                ],
              ),
              SizedBox(height: 4),
              Text(
                'Psicología Clínica • Enfoque TCC • Reg. Nac. 8421',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          key: const Key('refreshAgendaButton'),
          tooltip: 'Actualizar agenda',
          onPressed: () => _showNotice('Agenda actualizada.'),
          icon: const Icon(Icons.sync_rounded, color: _blue),
          style: IconButton.styleFrom(
            side: const BorderSide(color: _line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
          ),
        ),
        PopupMenuButton<_ProfileAction>(
          tooltip: 'Perfil de la doctora',
          onSelected: (action) {
            if (action == _ProfileAction.logout) {
              widget.onLogout?.call();
            } else {
              _showNotice('Perfil profesional de Dra. Yani Casiani.');
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _ProfileAction.profile,
              child: ListTile(
                leading: Icon(Icons.person_outline_rounded),
                title: Text('Ver perfil'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _ProfileAction.logout,
              child: ListTile(
                leading: Icon(Icons.logout_rounded),
                title: Text('Cerrar sesión'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
          child: const Icon(Icons.more_vert_rounded, color: _blue),
        ),
      ],
    );
  }

  Widget _buildDateSelector() {
    return Row(
      children: [
        for (var offset = 0; offset < 5; offset++) ...[
          if (offset > 0) const SizedBox(width: 8),
          Expanded(
            child: _DateCard(
              date: _today.add(Duration(days: offset)),
              dayLabel: _weekdayNames[(_today.weekday - 1 + offset) % 7],
              selected: offset == _selectedDayOffset,
              onTap: () => setState(() => _selectedDayOffset = offset),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        const Expanded(
          child: _SummaryCard(
            icon: Icons.calendar_month_outlined,
            label: 'CITAS',
            value: '4',
            subtitle: 'Programadas hoy',
            color: _green,
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: _SummaryCard(
            icon: Icons.warning_amber_rounded,
            label: 'ALERTAS',
            value: '1',
            subtitle: 'Preventiva activa',
            color: _rust,
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: _SummaryCard(
            icon: Icons.task_alt_rounded,
            label: 'TESTS',
            value: '100%',
            subtitle: 'Completados',
            color: _green,
          ),
        ),
      ],
    );
  }

  Widget _buildNextAppointment() {
    return _SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _Avatar(
                initials: 'KL',
                background: Color(0xFFE9ECE7),
                size: 56,
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Karen Lucia Zapata Castaño',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'serif',
                      ),
                    ),
                    SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Ficha #SV-2049',
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                        _Dot(),
                        Text(
                          'Sesión 8 • Consolidación',
                          style: TextStyle(
                            color: _green,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _IconText(
                icon: Icons.schedule_rounded,
                text: '18:30 - 19:20 hrs',
                color: _ink,
              ),
              _IconText(
                icon: Icons.lock_outline_rounded,
                text: 'Teleconsulta encriptada',
                color: _green,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F5F2),
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.checklist_rounded, color: _green, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(color: _ink, fontSize: 13, height: 1.5),
                      children: [
                        TextSpan(
                          text: 'Batería psicométrica completada hoy\n',
                          style: TextStyle(
                            color: _green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text: 'PHQ-9: 6/27 (Sintomatología leve) • GAD-7: 4/21\n(Ansiedad mínima). Disminución sostenida de rumiación.',
                          style: TextStyle(
                            color: Color(0xFF4E5855),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              key: const Key('joinVirtualSessionButton'),
              onPressed: () => _showNotice(
                'La sala virtual estará disponible 10 minutos antes de la consulta.',
              ),
              icon: const Icon(Icons.videocam_outlined),
              label: const Text('Ingresar a Sala Virtual'),
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () =>
                _showNotice('Ficha rápida de Karen Lucia Zapata Castaño.'),
            icon: const Icon(Icons.topic_outlined, size: 19),
            label: const Text('Ficha Rápida'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _ink,
              side: const BorderSide(color: _line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgenda() {
    return Column(
      children: [
        _AgendaTile(
          time: '16:00',
          initials: 'OF',
          patient: 'Oscar Flerez',
          description: 'Seguimiento Ansiedad Social',
          tag: 'Realizada',
          tagColor: _muted,
          completed: true,
          statusText: 'Test completado a tiempo • Notas clínicas guardadas',
        ),
        const SizedBox(height: 8),
        _AgendaTile(
          key: const Key('nextAgendaAppointment'),
          time: '18:30',
          initials: 'KL',
          patient: 'Karen Lucia Zapata',
          description: 'Terapia Individual TCC',
          tag: 'Listo para iniciar',
          tagColor: _green,
          highlighted: true,
          statusIcon: Icons.radio_button_checked_rounded,
        ),
        const SizedBox(height: 8),
        _AgendaTile(
          time: '20:00',
          initials: 'YC',
          patient: 'Yani Casiani',
          description: 'Primera Sesión Evaluación',
          tag: 'Presencial',
          tagColor: _muted,
          statusText: 'PHQ-9 pendiente (Límite: 18:00 hrs)',
          statusColor: _rust,
          actionLabel: 'Recordatorio',
          onAction: () =>
              _showNotice('Recordatorio enviado para completar el PHQ-9.'),
        ),
      ],
    );
  }

  Widget _buildRecentAlert() {
    return _SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _rustSoft,
                  border: Border.all(color: const Color(0xFFE2CCC3)),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(
                  Icons.trending_down_rounded,
                  color: _rust,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Jaider Mercado',
                            style: TextStyle(
                              color: _ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'serif',
                            ),
                          ),
                        ),
                        Text(
                          'Hace 2 horas',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                    SizedBox(height: 5),
                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          color: Color(0xFF4E5855),
                          fontSize: 13,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: 'Descenso afectivo marcado ('),
                          TextSpan(
                            text: '-35%',
                            style: TextStyle(color: _rust),
                          ),
                          TextSpan(
                            text: ') registrado en su autoreporte matutino. Ideación pasiva descartada, pero reporta anhedonia aguda.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: _line),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    _showNotice('Contacto seguro con Jaider Mercado.'),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                label: const Text('Contactar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ink,
                  side: const BorderSide(color: _line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () =>
                    _showNotice('Abriendo análisis de riesgo clínico.'),
                icon: const Icon(Icons.analytics_outlined, size: 17),
                label: const Text('Ver análisis de riesgo'),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('openAlertsDashboardButton'),
                onPressed: _openAlerts,
                icon: const Icon(Icons.notifications_active_outlined, size: 17),
                label: const Text('Ver todas las alertas'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _blue,
                  side: const BorderSide(color: _line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityCard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 480;
        final details = Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _greenSoft,
                border: Border.all(color: _line),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(
                Icons.edit_calendar_outlined,
                color: _green,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: _openPracticeSettings,
                borderRadius: BorderRadius.circular(5),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gestión de Turnos',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'serif',
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Ajustar disponibilidad en tiempo real',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        final action = OutlinedButton.icon(
          onPressed: () =>
              _showNotice('Gestión de disponibilidad y sobre-cupos.'),
          icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
          label: const Text('Sobre-cupo urgente'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _blue,
            side: const BorderSide(color: _blue),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
        return _SurfaceCard(
          padding: const EdgeInsets.all(14),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [details, const SizedBox(height: 10), action],
                )
              : Row(
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 12),
                    action,
                  ],
                ),
        );
      },
    );
  }
}

enum _ProfileAction { profile, logout }

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line, width: 1.2),
        borderRadius: BorderRadius.circular(5),
      ),
      child: child,
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.initials,
    required this.background,
    this.size = 44,
  });

  final String initials;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: _blue,
          fontSize: size * .27,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.date,
    required this.dayLabel,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final String dayLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : _muted;
    return Semantics(
      button: true,
      selected: selected,
      label: '$dayLabel ${date.day}',
      child: InkWell(
        key: Key('day-${date.day}'),
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: Container(
          height: 72,
          padding: EdgeInsets.zero,
          decoration: BoxDecoration(
            color: selected ? _blue : Colors.white,
            border: Border.all(color: selected ? _blue : _line, width: 1.2),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayLabel,
                style: TextStyle(
                  fontSize: 10,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 18,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : _ink,
                ),
              ),
              const SizedBox(height: 2),
              if (selected)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: const Text(
                    'HOY',
                    style: TextStyle(
                      color: Colors.white,
                        fontSize: 8,
                        height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                const Icon(Icons.circle, size: 5, color: Color(0xFFD0D5D0)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line, width: 1.2),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              fontFamily: 'serif',
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color == _rust ? _rust : _muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    this.trailing,
    this.icon,
    this.serif = false,
  });

  final String title;
  final Widget? trailing;
  final IconData? icon;
  final bool serif;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 11, color: _blue),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: serif ? _ink : _blue,
              fontSize: serif ? 20 : 13,
              fontWeight: FontWeight.w700,
              letterSpacing: serif ? 0 : .45,
              fontFamily: serif ? 'serif' : null,
            ),
          ),
        ),
        trailing ?? const SizedBox.shrink(),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: foreground.withValues(alpha: .2)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _IconText extends StatelessWidget {
  const _IconText({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.circle, size: 6, color: Color(0xFFD0D5D0));
  }
}

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({
    super.key,
    required this.time,
    required this.initials,
    required this.patient,
    required this.description,
    required this.tag,
    required this.tagColor,
    this.highlighted = false,
    this.completed = false,
    this.statusText,
    this.statusColor,
    this.statusIcon,
    this.actionLabel,
    this.onAction,
  });

  final String time;
  final String initials;
  final String patient;
  final String description;
  final String tag;
  final Color tagColor;
  final bool highlighted;
  final bool completed;
  final String? statusText;
  final Color? statusColor;
  final IconData? statusIcon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 480;
    return _SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        children: [
          if (narrow)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        time,
                        style: const TextStyle(
                          color: _blue,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _Avatar(
                      initials: initials,
                      background: highlighted
                          ? const Color(0xFFE8EEF1)
                          : const Color(0xFFF1F3F0),
                      size: 38,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _patientDetails()),
                  ],
                ),
                const SizedBox(height: 7),
                Align(
                  alignment: Alignment.centerRight,
                  child: _appointmentTag(),
                ),
              ],
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 58,
                  child: Text(
                    time,
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _Avatar(
                  initials: initials,
                  background: highlighted
                      ? const Color(0xFFE8EEF1)
                      : const Color(0xFFF1F3F0),
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(child: _patientDetails()),
                const SizedBox(width: 5),
                _appointmentTag(),
              ],
            ),
          if (statusText case final statusText?) ...[
            const Divider(height: 18, color: _line),
            Row(
              children: [
                Icon(
                  statusIcon ??
                      (completed
                          ? Icons.check_rounded
                          : Icons.hourglass_bottom_rounded),
                  color: statusColor ?? _green,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor ?? _green,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (actionLabel != null)
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.send_outlined, size: 14),
                  label: Text(actionLabel!),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blue,
                    side: const BorderSide(color: _line),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _patientDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          patient,
          style: const TextStyle(
            color: _ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 3),
        Text(description, style: const TextStyle(color: _muted, fontSize: 12)),
      ],
    );
  }

  Widget _appointmentTag() {
    return _Tag(
      label: tag,
      foreground: tagColor,
      background: tagColor == _green ? _greenSoft : const Color(0xFFF4F5F2),
    );
  }
}

class _ConfidentialityNotice extends StatelessWidget {
  const _ConfidentialityNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('confidentialityNotice'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F0),
        border: Border.all(color: _line, style: BorderStyle.solid),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 16, color: _green),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Aviso de Confidencialidad Sanitaria',
                  style: TextStyle(
                    color: _green,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 5),
          Text(
            'Los datos clínicos desplegados están sujetos al secreto profesional y normativa de protección de datos en salud. Cada acceso queda registrado con fines de trazabilidad pericial y deontológica.',
            style: TextStyle(
              color: Color(0xFF4E5855),
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
