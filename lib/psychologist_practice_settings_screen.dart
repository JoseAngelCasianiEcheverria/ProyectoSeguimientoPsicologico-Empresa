import 'package:flutter/material.dart';
import 'package:mindjora_clinica/psychologist_profile_screen.dart';

const _settingsPage = Color(0xFFF8F9F6);
const _settingsInk = Color(0xFF25343D);
const _settingsMuted = Color(0xFF5C6970);
const _settingsLine = Color(0xFFD5DAD4);
const _settingsGreen = Color(0xFF315F53);
const _settingsPanel = Color(0xFFF4F5F2);

class PsychologistPracticeSettingsScreen extends StatefulWidget {
  const PsychologistPracticeSettingsScreen({super.key, this.onLogout});

  /// Se reenvia al perfil: desde esta pantalla tambien se puede abrir, y el
  /// cierre de sesion lo resuelve el navegador raiz, no esta pantalla.
  final VoidCallback? onLogout;

  @override
  State<PsychologistPracticeSettingsScreen> createState() =>
      _PsychologistPracticeSettingsScreenState();
}

class _PsychologistPracticeSettingsScreenState
    extends State<PsychologistPracticeSettingsScreen> {
  bool _teleconsultation = true;
  bool _inPerson = true;
  bool _corporate = true;
  bool _socialSlots = true;
  bool _preSessionEvaluation = true;
  int _socialSlotCount = 2;
  int _bufferMinutes = 10;
  String _cancellationNotice = '12 horas';

  final Map<String, bool> _activeDays = {
    'LUN': true,
    'MAR': true,
    'MIÉ': true,
    'JUE': true,
    'VIE': true,
    'S-D': false,
  };

  static const _schedules = <(String, String, String)>[
    ('LUN', '14:00 - 19:00 hrs', '3 slots disponibles'),
    ('MAR', '09:00-13:00 / 16:00-20:00', 'Turno partido (Activo)'),
    ('MIÉ', '15:00 - 20:00 hrs', 'Tarde clínica (Activo)'),
    ('JUE', '09:00 - 13:00 hrs', 'Mañana (Activo)'),
    ('VIE', '14:00 - 18:00 hrs', 'Tarde (Activo)'),
    ('S-D', 'Sábado & Domingo', 'Desactivado · Período de descanso'),
  ];

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _settingsInk,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _settingsPage,
      appBar: AppBar(
        backgroundColor: _settingsPage,
        surfaceTintColor: _settingsPage,
        title: const SizedBox.shrink(),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 26),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildIntro(),
                  const SizedBox(height: 14),
                  _buildModalities(),
                  const SizedBox(height: 14),
                  _buildTariffs(),
                  const SizedBox(height: 14),
                  _buildReservationRules(),
                  const SizedBox(height: 14),
                  _buildWeeklySchedule(),
                  const SizedBox(height: 12),
                  _buildSyncNotice(),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      key: const Key('savePracticeSettingsButton'),
                      onPressed: () => _showNotice(
                        'Los cambios se aplicarán cuando la agenda esté conectada.',
                      ),
                      icon: const Icon(Icons.upload_outlined, size: 19),
                      label: const Text('Actualizar Calendario y Tarifas'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _settingsGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return _SettingsCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'FASE 1 · PRÁCTICA CLÍNICA',
                style: TextStyle(
                  color: _settingsMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .35,
                ),
              ),
              const _SettingsBadge(
                label: 'Sincronizado',
                icon: Icons.sync_rounded,
                color: _settingsGreen,
              ),
              TextButton.icon(
                key: const Key('openProfileFromSettings'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PsychologistProfileScreen(
                        onLogout: widget.onLogout,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.person_outline_rounded, size: 18),
                label: const Text('Mi perfil'),
                style: TextButton.styleFrom(
                  foregroundColor: _settingsGreen,
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Volver a la agenda',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.calendar_month_outlined,
                  color: _settingsGreen,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Gestión de Práctica y Tarifas',
            style: TextStyle(
              color: _settingsInk,
              fontSize: 22,
              height: 1.2,
              fontWeight: FontWeight.w700,
              fontFamily: 'serif',
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Configura tus bloques atómicos de atención y esquema de honorarios clínicos.',
            style: TextStyle(color: _settingsMuted, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildModalities() {
    return _SettingsSection(
      icon: Icons.monitor_heart_outlined,
      title: 'Modalidad de Atención',
      trailing: const _SettingsBadge(label: '2 activas'),
      child: Column(
        children: [
          _modalityRow(
            icon: Icons.videocam_outlined,
            title: 'Teleconsulta Mindjora',
            subtitle: 'Video WebRTC cifrado end-to-end',
            value: _teleconsultation,
            onChanged: (value) => setState(() => _teleconsultation = value),
          ),
          const SizedBox(height: 8),
          _modalityRow(
            icon: Icons.apartment_outlined,
            title: 'Consulta Presencial',
            subtitle: 'Sede Consultorio Norte · Cra 15 #93',
            value: _inPerson,
            onChanged: (value) => setState(() => _inPerson = value),
          ),
        ],
      ),
    );
  }

  Widget _modalityRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return _InsetCard(
      child: Row(
        children: [
          _IconTile(icon: icon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _settingsInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: _settingsMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Switch.adaptive(
            value: value,
            activeTrackColor: _settingsGreen,
            activeThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFD5D9D5),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildTariffs() {
    return _SettingsSection(
      icon: Icons.credit_card_outlined,
      title: 'Esquema de Tarifas y Convenios',
      trailing: const _SettingsBadge(
        label: 'B2B Activo',
        icon: Icons.check_rounded,
        color: _settingsGreen,
      ),
      child: Column(
        children: [
          _InsetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tarifa Particular Estándar',
                        style: TextStyle(
                          color: _settingsInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _SettingsBadge(label: 'Particular'),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Sesión clínica de 50 minutos',
                  style: TextStyle(color: _settingsMuted, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _settingsPanel,
                    border: Border.all(color: _settingsLine),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '\$ 40 USD / 150.000 COP',
                          style: TextStyle(
                            color: _settingsInk,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('editStandardRateButton'),
                        tooltip: 'Editar tarifa particular',
                        onPressed: () => _showNotice(
                          'La edición de tarifas estará disponible al conectar el servicio de pagos.',
                        ),
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: _settingsMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          _corporateRateCard(),
          const SizedBox(height: 9),
          _socialRateCard(),
        ],
      ),
    );
  }

  Widget _corporateRateCard() {
    return _InsetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.business_outlined,
                size: 18,
                color: _settingsGreen,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Red Corporativa Mindjora',
                  style: TextStyle(
                    color: _settingsInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Switch.adaptive(
                value: _corporate,
                activeTrackColor: _settingsGreen,
                activeThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFD5D9D5),
                onChanged: (value) => setState(() => _corporate = value),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _settingsPanel,
              border: Border.all(color: _settingsLine),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'InnovTech y convenios B2B',
                  style: TextStyle(
                    color: _settingsBlue,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Tarifa institucional acordada:\n\$35 USD garantizada con copago 100% cubierto por la empresa empleadora.',
                  style: TextStyle(
                    color: _settingsMuted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Aceptar pacientes por convenio',
                  style: TextStyle(color: _settingsMuted, fontSize: 11),
                ),
              ),
              Text(
                _corporate ? 'Activo' : 'Inactivo',
                style: const TextStyle(
                  color: _settingsGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _socialRateCard() {
    return _InsetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.volunteer_activism_outlined,
                size: 18,
                color: _settingsGreen,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tarifa Social / Cupos Diferenciados',
                      style: TextStyle(
                        color: _settingsInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Honorario ajustado para casos especiales',
                      style: TextStyle(color: _settingsMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _socialSlots,
                activeTrackColor: _settingsGreen,
                activeThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFD5D9D5),
                onChanged: (value) => setState(() => _socialSlots = value),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: _settingsPanel,
              border: Border.all(color: _settingsLine),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Cupos activos subvencionados:',
                    style: TextStyle(color: _settingsMuted, fontSize: 11),
                  ),
                ),
                IconButton(
                  key: const Key('decreaseSocialSlotsButton'),
                  tooltip: 'Reducir cupos activos',
                  onPressed: _socialSlotCount == 0
                      ? null
                      : () => setState(() => _socialSlotCount--),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.remove, size: 17),
                ),
                Text(
                  '$_socialSlotCount',
                  style: const TextStyle(
                    color: _settingsInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  key: const Key('increaseSocialSlotsButton'),
                  tooltip: 'Aumentar cupos activos',
                  onPressed: () => setState(() => _socialSlotCount++),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add, size: 17),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReservationRules() {
    return _SettingsSection(
      icon: Icons.tune_rounded,
      title: 'Parámetros de Reserva y Reglas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Buffer entre sesiones',
                  style: TextStyle(
                    color: _settingsInk,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                'Notas y respiro',
                style: TextStyle(color: _settingsMuted, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final minutes in [10, 15, 20]) ...[
                if (minutes != 10) const SizedBox(width: 8),
                Expanded(
                  child: _OptionButton(
                    label: '$minutes min',
                    selected: minutes == _bufferMinutes,
                    onTap: () => setState(() => _bufferMinutes = minutes),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Espacio de enfriamiento cognitivo y transcripción SOAP.',
            style: TextStyle(color: _settingsMuted, fontSize: 10),
          ),
          const SizedBox(height: 12),
          _InsetCard(
            child: Row(
              children: [
                const _IconTile(icon: Icons.assignment_outlined),
                const SizedBox(width: 9),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Evaluación Pre-sesión (GAD/PHQ)',
                        style: TextStyle(
                          color: _settingsInk,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Obligatorio 2 horas antes de la sesión para desbloquear sala clínica.',
                        style: TextStyle(
                          color: _settingsMuted,
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Switch.adaptive(
                  value: _preSessionEvaluation,
                  activeTrackColor: _settingsGreen,
                  activeThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFFD5D9D5),
                  onChanged: (value) =>
                      setState(() => _preSessionEvaluation = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Política de cancelación anticipada',
            style: TextStyle(
              color: _settingsInk,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            key: const Key('cancellationPolicyDropdown'),
            initialValue: _cancellationNotice,
            decoration: InputDecoration(
              filled: true,
              fillColor: _settingsPanel,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
              border: OutlineInputBorder(
                borderSide: const BorderSide(color: _settingsLine),
                borderRadius: BorderRadius.circular(4),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: _settingsLine),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            items: const [
              DropdownMenuItem(value: '12 horas', child: Text('12 horas')),
              DropdownMenuItem(value: '24 horas', child: Text('24 horas')),
              DropdownMenuItem(value: '48 horas', child: Text('48 horas')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _cancellationNotice = value);
            },
          ),
          const SizedBox(height: 5),
          Text(
            'Mínimo $_cancellationNotice antes sin penalidad. '
            'Cancelaciones posteriores retendrán el 50% de la tarifa pactada.',
            style: const TextStyle(
              color: _settingsMuted,
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklySchedule() {
    final activeCount = _activeDays.values.where((active) => active).length;
    return _SettingsSection(
      icon: Icons.schedule_rounded,
      title: 'Horarios Semanales Atómicos',
      trailing: _SettingsBadge(label: '$activeCount días on'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Franjas sincronizadas directamente con Google Calendar y Serena Meet.',
            style: TextStyle(color: _settingsMuted, fontSize: 11, height: 1.4),
          ),
          const SizedBox(height: 9),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: _settingsLine),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Column(
              children: [
                for (var index = 0; index < _schedules.length; index++)
                  _scheduleRow(
                    day: _schedules[index].$1,
                    hours: _schedules[index].$2,
                    description: _schedules[index].$3,
                    last: index == _schedules.length - 1,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('addScheduleRangeButton'),
            onPressed: () => _showNotice(
              'La edición de franjas se habilitará al conectar tu calendario.',
            ),
            icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
            label: const Text('Agregar franja horaria'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _settingsGreen,
              backgroundColor: _settingsPanel,
              side: const BorderSide(color: _settingsLine),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scheduleRow({
    required String day,
    required String hours,
    required String description,
    required bool last,
  }) {
    final active = _activeDays[day] ?? false;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: active ? Colors.white : const Color(0xFFF4F5F3),
        border: last
            ? null
            : const Border(bottom: BorderSide(color: _settingsLine)),
      ),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? _settingsPanel : const Color(0xFFECEEEB),
              border: Border.all(color: _settingsLine),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              day,
              style: TextStyle(
                color: active ? _settingsInk : _settingsMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hours,
                  style: TextStyle(
                    color: active ? _settingsInk : _settingsMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  active ? description : 'Desactivado · Período de descanso',
                  style: TextStyle(
                    color: active ? _settingsGreen : _settingsMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Switch.adaptive(
            key: Key('schedule-$day'),
            value: active,
            activeTrackColor: _settingsGreen,
            activeThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFD5D9D5),
            onChanged: (value) => setState(() => _activeDays[day] = value),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncNotice() {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _settingsPanel,
        border: Border.all(color: _settingsLine),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: _settingsMuted),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Las modificaciones de disponibilidad impactarán en tiempo real la agenda compartida de Mindjora y las reservas de aseguradoras autorizadas.',
              style: TextStyle(
                color: _settingsMuted,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _settingsBlue = Color(0xFF405E78);

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _settingsLine),
        borderRadius: BorderRadius.circular(4),
      ),
      child: child,
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: _settingsBlue, size: 17),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _settingsInk,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'serif',
                  ),
                ),
              ),
              trailing ?? const SizedBox.shrink(),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 9),
            child: Divider(height: 1, color: _settingsLine),
          ),
          child,
        ],
      ),
    );
  }
}

class _InsetCard extends StatelessWidget {
  const _InsetCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _settingsLine),
        borderRadius: BorderRadius.circular(4),
      ),
      child: child,
    );
  }
}

class _SettingsBadge extends StatelessWidget {
  const _SettingsBadge({
    required this.label,
    this.icon,
    this.color = _settingsMuted,
  });

  final String label;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F3),
        border: Border.all(color: _settingsLine),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 12),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 29,
      height: 29,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _settingsPanel,
        border: Border.all(color: _settingsLine),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Icon(icon, color: _settingsBlue, size: 16),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? Colors.white : _settingsMuted,
        backgroundColor: selected ? _settingsGreen : _settingsPanel,
        side: BorderSide(color: selected ? _settingsGreen : _settingsLine),
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
