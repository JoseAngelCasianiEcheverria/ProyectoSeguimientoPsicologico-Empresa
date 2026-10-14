import 'package:flutter/material.dart';

const _homeInk = Color(0xFF24313A);
const _homeMuted = Color(0xFF5D6A72);
const _homeBlue = Color(0xFF19364D);
const _homePage = Color(0xFFF4F5F2);
const _homeLine = Color(0xFFD3D8D1);
const _homeGreen = Color(0xFF376756);

class PsychologistHomeScreen extends StatefulWidget {
  const PsychologistHomeScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<PsychologistHomeScreen> createState() =>
      _PsychologistHomeScreenState();
}

class _PsychologistHomeScreenState extends State<PsychologistHomeScreen> {
  int _selectedDestination = 0;
  int _selectedDayOffset = 0;

  static const _weekdays = ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];

  DateTime get _selectedDate =>
      DateUtils.dateOnly(DateTime.now()).add(Duration(days: _selectedDayOffset));

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _homeInk,
        ),
      );
  }

  void _showAppointmentDetails(_Appointment appointment) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                appointment.patient,
                style: const TextStyle(
                  color: _homeInk,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _DetailRow(
                icon: Icons.schedule_rounded,
                text: '${appointment.time} · 50 min',
              ),
              const SizedBox(height: 8),
              _DetailRow(
                icon: Icons.psychology_outlined,
                text: appointment.sessionType,
              ),
              const SizedBox(height: 8),
              const _DetailRow(
                icon: Icons.lock_outline_rounded,
                text:
                    'Los detalles clínicos solo están disponibles para el '
                    'profesional autenticado.',
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Cerrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleProfileAction(_ProfileAction action) {
    switch (action) {
      case _ProfileAction.profile:
        _showNotice(
          'El perfil profesional estará disponible al iniciar sesión.',
        );
      case _ProfileAction.logout:
        if (widget.onLogout != null) {
          widget.onLogout!();
        } else {
          _showNotice('La autenticación aún no está conectada.');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _homePage,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: _homePage,
        surfaceTintColor: _homePage,
        titleSpacing: 20,
        title: const _BrandHeader(),
        actions: [
          IconButton(
            tooltip: 'Notificaciones',
            onPressed: () => _showNotice(
              'No tienes notificaciones nuevas en esta demostración.',
            ),
            icon: Badge(
              smallSize: 9,
              backgroundColor: _homeBlue,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 18),
            child: PopupMenuButton<_ProfileAction>(
              tooltip: 'Perfil de la doctora',
              onSelected: _handleProfileAction,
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
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _homeBlue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text(
                    'YC',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: _buildDestination(constraints.maxWidth),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedDestination,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE7ECF0),
        onDestinationSelected: (index) {
          setState(() => _selectedDestination = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Pacientes',
          ),
          NavigationDestination(
            icon: Icon(Icons.notification_important_outlined),
            selectedIcon: Icon(Icons.notification_important_rounded),
            label: 'Alertas',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }

  Widget _buildDestination(double availableWidth) {
    switch (_selectedDestination) {
      case 1:
        return _buildSimpleDestination(
          title: 'Pacientes',
          subtitle: 'Tu directorio clínico',
          icon: Icons.people_outline_rounded,
          message:
              'La información de pacientes aparecerá cuando conectes tu '
              'cuenta profesional.',
        );
      case 2:
        return _buildSimpleDestination(
          title: 'Alertas clínicas',
          subtitle: 'Seguimientos que requieren atención',
          icon: Icons.notification_important_outlined,
          message:
              'Las alertas reales se mostrarán en un entorno autenticado y '
              'protegido.',
        );
      case 3:
        return _buildSimpleDestination(
          title: 'Ajustes',
          subtitle: 'Preferencias de tu consultorio',
          icon: Icons.tune_rounded,
          message:
              'Las preferencias del perfil estarán disponibles al conectar '
              'el servicio de identidad.',
        );
      default:
        return _buildAgenda(availableWidth);
    }
  }

  Widget _buildAgenda(double availableWidth) {
    final isWide = availableWidth >= 760;
    final appointments = _selectedDayOffset == 0
        ? const [
            _Appointment(
              time: '09:00',
              patient: 'María López',
              sessionType: 'Seguimiento terapéutico',
              status: _AppointmentStatus.completed,
            ),
            _Appointment(
              time: '13:30',
              patient: 'Laura Méndez',
              sessionType: 'Consulta individual',
              status: _AppointmentStatus.upcoming,
            ),
            _Appointment(
              time: '16:00',
              patient: 'Andrés Ruiz',
              sessionType: 'Sesión de seguimiento',
              status: _AppointmentStatus.upcoming,
            ),
          ]
        : const [
            _Appointment(
              time: '10:30',
              patient: 'Cita disponible',
              sessionType: 'Horario reservado en agenda',
              status: _AppointmentStatus.upcoming,
            ),
          ];
    final upcomingAppointments = appointments
        .where((appointment) => appointment.status == _AppointmentStatus.upcoming)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _DemoNotice(),
        const SizedBox(height: 12),
        _buildProfessionalProfile(),
        const SizedBox(height: 14),
        _buildDateSelector(),
        const SizedBox(height: 12),
        _buildSummaryCards(isWide),
        const SizedBox(height: 22),
        _SectionHeading(
          title: 'Próxima consulta',
          trailing: _QuietBadge(
            label: upcomingAppointments.isEmpty
                ? 'Agenda del día'
                : 'Siguiente horario',
            color: _homeBlue,
          ),
        ),
        const SizedBox(height: 10),
        if (upcomingAppointments.isNotEmpty)
          _buildNextAppointmentCard(upcomingAppointments.first),
        const SizedBox(height: 22),
        _SectionHeading(
          title: _selectedDayOffset == 0
              ? 'Agenda de hoy'
              : 'Agenda del ${_weekdays[_selectedDate.weekday - 1].toLowerCase()}',
          trailing: Text(
            '${appointments.length} citas',
            style: const TextStyle(color: _homeMuted, fontSize: 13),
          ),
        ),
        const SizedBox(height: 10),
        for (final appointment in appointments) ...[
          _AppointmentTile(
            appointment: appointment,
            onTap: () => _showAppointmentDetails(appointment),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        _buildRecentAlert(),
        const SizedBox(height: 12),
        _buildAvailabilityCard(),
        const SizedBox(height: 12),
        const _ConfidentialityNotice(),
      ],
    );
  }

  Widget _buildProfessionalProfile() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _homeLine)),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFE8ECE8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: _homeBlue,
              size: 31,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      'Dra. Yani Casiani',
                      style: TextStyle(
                        color: _homeInk,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'serif',
                      ),
                    ),
                    Icon(
                      Icons.verified_rounded,
                      color: _homeGreen,
                      size: 17,
                    ),
                  ],
                ),
                SizedBox(height: 3),
                Text(
                  'Psicología clínica · Enfoque TCC',
                  style: TextStyle(color: _homeMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('refreshAgendaButton'),
            tooltip: 'Actualizar agenda',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'La sincronización estará disponible al conectar la agenda.',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            ),
            icon: const Icon(Icons.sync_rounded, color: _homeBlue),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    final today = DateUtils.dateOnly(DateTime.now());
    return SizedBox(
      height: 78,
      child: Row(
        children: [
          for (var offset = 0; offset < 5; offset++) ...[
            if (offset > 0) const SizedBox(width: 8),
            Expanded(
              child: _DateCard(
                date: today.add(Duration(days: offset)),
                dayLabel: _weekdays[today.add(Duration(days: offset)).weekday -
                    1],
                selected: offset == _selectedDayOffset,
                onTap: () => setState(() => _selectedDayOffset = offset),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCards(bool isWide) {
    final cards = [
      _SummaryCard(
        icon: Icons.event_available_outlined,
        label: 'Citas',
        value: _selectedDayOffset == 0 ? '3' : '1',
        supportingText: 'Programadas hoy',
        color: _homeBlue,
      ),
      const _SummaryCard(
        icon: Icons.warning_amber_rounded,
        label: 'Alertas',
        value: '1',
        supportingText: 'Pendiente de revisar',
        color: Color(0xFF8C5A4A),
      ),
      const _SummaryCard(
        icon: Icons.task_alt_rounded,
        label: 'Seguimiento',
        value: '100%',
        supportingText: 'Registros al día',
        color: _homeGreen,
      ),
    ];

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < cards.length; index++) ...[
            if (index > 0) const SizedBox(width: 12),
            Expanded(child: cards[index]),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final card in cards)
              SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }

  Widget _buildNextAppointmentCard(_Appointment appointment) {
    return _SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8ECE8),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: _homeBlue,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patient,
                      style: const TextStyle(
                        color: _homeInk,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'serif',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      appointment.sessionType,
                      style: const TextStyle(color: _homeMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _InlineInfo(
                icon: Icons.schedule_rounded,
                text: '${appointment.time} · 50 min',
              ),
              const _InlineInfo(
                icon: Icons.lock_outline_rounded,
                text: 'Sesión confidencial',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF0EC),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: _homeLine),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: _homeBlue, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'La información de la sesión se mostrará de forma segura '
                    'cuando se autentique tu cuenta.',
                    style: TextStyle(
                      color: _homeMuted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              key: const Key('joinConsultationButton'),
              onPressed: () => _showNotice(
                'La sala virtual estará disponible al conectar el servicio de citas.',
              ),
              icon: const Icon(Icons.videocam_outlined, size: 20),
              label: const Text('Ingresar a Sala Virtual'),
              style: FilledButton.styleFrom(
                backgroundColor: _homeBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => _showAppointmentDetails(appointment),
              icon: const Icon(Icons.assignment_outlined, size: 19),
              label: const Text('Ficha rápida'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _homeInk,
                side: const BorderSide(color: _homeLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAlert() {
    return _SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionHeading(
            title: 'Alertas clínicas recientes',
            trailing: _QuietBadge(
              label: '1 activa',
              color: Color(0xFF8C5A4A),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EFEB),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: Color(0xFF8C5A4A),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seguimiento requiere revisión',
                      style: TextStyle(
                        color: _homeInk,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Hay una nota clínica pendiente de revisar. '
                      'Consulta el expediente en un entorno autenticado.',
                      style: TextStyle(
                        color: _homeMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _selectedDestination = 2),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: const Text('Revisar alertas'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _homeBlue,
                side: const BorderSide(color: _homeLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityCard() {
    return _SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.event_note_outlined, color: _homeBlue, size: 23),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gestión de turnos',
                  style: TextStyle(
                    color: _homeInk,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Ajusta tu disponibilidad semanal',
                  style: TextStyle(color: _homeMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => _showNotice(
              'La disponibilidad se podrá administrar al conectar la agenda.',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: _homeBlue,
              side: const BorderSide(color: _homeLine),
            ),
            child: const Text('Administrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleDestination({
    required String title,
    required String subtitle,
    required IconData icon,
    required String message,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _DemoNotice(),
        const SizedBox(height: 20),
        Text(
          title,
          style: const TextStyle(
            color: _homeInk,
            fontFamily: 'serif',
            fontSize: 27,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: _homeMuted, fontSize: 14)),
        const SizedBox(height: 16),
        _SurfaceCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(icon, size: 42, color: _homeBlue),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _homeMuted,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              if (_selectedDestination != 0) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _selectedDestination = 0),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text('Volver a la agenda'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

enum _ProfileAction { profile, logout }

enum _AppointmentStatus { completed, upcoming }

class _Appointment {
  const _Appointment({
    required this.time,
    required this.patient,
    required this.sessionType,
    required this.status,
  });

  final String time;
  final String patient;
  final String sessionType;
  final _AppointmentStatus status;
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _homeGreen,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Center(
            child: Text(
              'M',
              style: TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w700,
                fontFamily: 'serif',
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    'MINDJORA',
                    style: TextStyle(
                      color: _homeGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  _QuietBadge(label: 'PORTAL CLÍNICO', color: _homeGreen),
                ],
              ),
              Text(
                'Agenda de Consulta',
                style: TextStyle(
                  color: _homeInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'serif',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('demoDataNotice'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0EC),
        border: Border.all(color: _homeLine),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: _homeBlue, size: 16),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Vista de demostración · La agenda clínica no está conectada.',
              style: TextStyle(color: _homeMuted, fontSize: 12, height: 1.4),
            ),
          ),
        ],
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
    final color = selected ? Colors.white : _homeInk;
    return Material(
      color: selected ? _homeBlue : Colors.white,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        key: Key('day-${date.day}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: selected ? _homeBlue : _homeLine),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayLabel,
                style: TextStyle(
                  color: color.withValues(alpha: 0.85),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${date.day}',
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              if (date == DateUtils.dateOnly(DateTime.now()))
                Text(
                  'HOY',
                  style: TextStyle(
                    color: color.withValues(alpha: 0.8),
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else
                Icon(
                  Icons.circle,
                  size: 5,
                  color: color.withValues(alpha: 0.35),
                ),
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
    required this.supportingText,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String supportingText;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _homeMuted, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            supportingText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _homeMuted, fontSize: 10, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({
    required this.appointment,
    required this.onTap,
  });

  final _Appointment appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final completed = appointment.status == _AppointmentStatus.completed;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: _homeLine),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                child: Text(
                  appointment.time,
                  style: const TextStyle(
                    color: _homeBlue,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F1EE),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: _homeBlue,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patient,
                      style: const TextStyle(
                        color: _homeInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'serif',
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appointment.sessionType,
                      style: const TextStyle(color: _homeMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _QuietBadge(
                label: completed ? 'Completada' : 'Agendada',
                color: completed ? _homeGreen : _homeBlue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _homeInk,
              fontFamily: 'serif',
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _InlineInfo extends StatelessWidget {
  const _InlineInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _homeMuted, size: 15),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(color: _homeMuted, fontSize: 12),
        ),
      ],
    );
  }
}

class _QuietBadge extends StatelessWidget {
  const _QuietBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _homeLine),
      ),
      child: child,
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _homeBlue, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: _homeMuted,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfidentialityNotice extends StatelessWidget {
  const _ConfidentialityNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF3EF),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _homeGreen, style: BorderStyle.solid),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, color: _homeGreen, size: 18),
          SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aviso de confidencialidad sanitaria',
                  style: TextStyle(
                    color: _homeGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Los datos clínicos requieren acceso autenticado. Esta vista '
                  'solo contiene información ficticia de demostración.',
                  style: TextStyle(
                    color: _homeMuted,
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
