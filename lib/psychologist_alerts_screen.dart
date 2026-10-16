import 'package:flutter/material.dart';

const _page = Color(0xFFF7F8F5);
const _ink = Color(0xFF28353E);
const _muted = Color(0xFF596A74);
const _line = Color(0xFFD1D8D2);
const _blue = Color(0xFF405E78);
const _green = Color(0xFF187B5B);
const _greenSoft = Color(0xFFE9F4EB);
const _amber = Color(0xFF9C6B18);
const _amberSoft = Color(0xFFF7F4EC);
const _red = Color(0xFF984D3C);
const _redSoft = Color(0xFFF6EFEC);

class PsychologistAlertsScreen extends StatefulWidget {
  const PsychologistAlertsScreen({super.key});

  @override
  State<PsychologistAlertsScreen> createState() =>
      _PsychologistAlertsScreenState();
}

class _PsychologistAlertsScreenState extends State<PsychologistAlertsScreen> {
  int _selectedTab = 0;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        surfaceTintColor: _page,
        title: const Text(
          'Alertas',
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w700,
            fontFamily: 'serif',
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 18),
                  _buildTabs(),
                  const SizedBox(height: 16),
                  if (_selectedTab == 0) ...[
                    _buildCriticalAlerts(),
                    const SizedBox(height: 20),
                    _buildGlobalTrends(),
                    const SizedBox(height: 14),
                    _buildSafetyProtocol(),
                  ] else if (_selectedTab == 1)
                    _buildFollowUp()
                  else
                    _buildMetrics(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _redSoft,
            border: Border.all(color: const Color(0xFFE2CFC8)),
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Icon(Icons.power_settings_new_rounded, color: _red),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alertas Tempranas y Evolución',
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'serif',
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Monitoreo continuo de fluctuaciones anímicas y adherencia terapéutica en tiempo real.',
                style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF1ED),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        children: [
          _tabButton(label: 'Alertas Críticas', index: 0, badge: '2'),
          _tabButton(label: 'Seguimiento', index: 1),
          _tabButton(label: 'Métricas', index: 2),
        ],
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required int index,
    String? badge,
  }) {
    final selected = _selectedTab == index;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          key: Key('alertsTab-$index'),
          borderRadius: BorderRadius.circular(4),
          onTap: () => setState(() => _selectedTab = index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? _blue : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? Colors.white : _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCriticalAlerts() {
    return Column(
      children: [
        _AlertCard(
          key: const Key('criticalAlertJaider'),
          initials: 'JM',
          patient: 'Jaider Mercado',
          tag: '-42% ÁNIMO',
          tagColor: _red,
          tagBackground: _redSoft,
          status: 'ALERTA ROJA • PRIORIDAD INMEDIATA',
          statusColor: _red,
          severity: _AlertSeverity.red,
          description: const TextSpan(
            children: [
              TextSpan(text: 'Caída de ánimo abrupta del '),
              TextSpan(
                text: '42% en 72 horas',
                style: TextStyle(color: _red, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: ' con detección de palabras clave críticas (”agotamiento insostenible”, ”no responder”) en check-in nocturno.',
              ),
            ],
          ),
          footer: const [
            _FooterInfo(
              icon: Icons.history_rounded,
              text: 'Última cita: Hace 6d',
            ),
            _FooterInfo(
              icon: Icons.event_busy_outlined,
              text: 'Próxima: En 8 días (Demasiado lejana)',
              color: _red,
            ),
          ],
          primaryAction: 'Adelantar Cita / Slot Prioritario',
          primaryIcon: Icons.event_available_outlined,
          secondaryAction: 'Contactar',
          secondaryIcon: Icons.call_outlined,
          secondaryColor: _muted,
          onPrimaryAction: () =>
              _showNotice('Se ha solicitado priorizar una cita con Jaider.'),
          onSecondaryAction: () =>
              _showNotice('Iniciando contacto seguro con Jaider Mercado.'),
        ),
        const SizedBox(height: 12),
        _AlertCard(
          key: const Key('criticalAlertKaren'),
          initials: 'KZ',
          patient: 'Karen Lucia Zapata',
          tag: 'GAD-7 +3 PTS',
          tagColor: _amber,
          tagBackground: _amberSoft,
          status: 'ALERTA ÁMBAR • PRIORIDAD MODERADA',
          statusColor: _amber,
          severity: _AlertSeverity.amber,
          description: const TextSpan(
            children: [
              TextSpan(
                text: 'Inasistencia reiterada a tareas de diario (3 días consecutivos sin registro) con incremento de ',
              ),
              TextSpan(
                text: '+3 puntos en GAD-7 semanal',
                style: TextStyle(color: _amber, fontWeight: FontWeight.w700),
              ),
              TextSpan(text: ' respecto al baseline.'),
            ],
          ),
          metricsLine: const TextSpan(
            children: [
              TextSpan(text: 'Adherencia TCC: '),
              TextSpan(
                text: '32% (-25%)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: ' Score GAD-7: '),
              TextSpan(
                text: '14 / 21',
                style: TextStyle(color: _amber, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          primaryAction: 'Recordatorio de tarea TCC',
          primaryIcon: Icons.notifications_active_outlined,
          primaryColor: _green,
          primaryBackground: _greenSoft,
          secondaryAction: 'Notificar Acompañante (OPER 1)',
          secondaryIcon: Icons.support_agent_rounded,
          secondaryColor: _muted,
          onPrimaryAction: () =>
              _showNotice('Recordatorio de tarea enviado a Karen Lucia.'),
          onSecondaryAction: () =>
              _showNotice('Se notificará al acompañante autorizado.'),
        ),
      ],
    );
  }

  Widget _buildGlobalTrends() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.analytics_outlined, color: _green, size: 19),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Tendencias Globales de Pacientes',
                style: TextStyle(
                  color: _ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'serif',
                ),
              ),
            ),
            Text(
              'N = 48\nactivos',
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Distribución Clínica del Panel',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _MetricBadge(
                    text: 'Corte 7d',
                    foreground: _green,
                    background: _greenSoft,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: const SizedBox(
                  height: 14,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 78,
                        child: ColoredBox(color: Color(0xFF0EAF82)),
                      ),
                      Expanded(
                        flex: 14,
                        child: ColoredBox(color: Color(0xFFF59E0B)),
                      ),
                      Expanded(
                        flex: 8,
                        child: ColoredBox(color: Color(0xFF965D4C)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Expanded(
                    child: _DistributionTile(
                      percentage: '78%',
                      label: 'Mejoría /\nEstables',
                      color: _green,
                      background: Color(0xFFF0FBF4),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _DistributionTile(
                      percentage: '14%',
                      label: 'En observación',
                      color: _amber,
                      background: Color(0xFFFFFAEB),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _DistributionTile(
                      percentage: '8%',
                      label: 'Intervención',
                      color: _red,
                      background: _redSoft,
                    ),
                  ),
                ],
              ),
              const Divider(height: 20, color: _line),
              _buildAdherenceChart(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAdherenceChart() {
    const values = [65, 72, 68, 80, 84, 58, 76];
    const labels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Adherencia semanal a tareas TCC y diario',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Cumplimiento diario sobre registro esperado',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _MetricBadge(
              text: 'Promedio\n74%',
              foreground: _green,
              background: _greenSoft,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _line),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 142,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < values.length; i++)
                      Expanded(
                        child: _BarColumn(
                          value: values[i],
                          label: labels[i],
                          color: i == 5
                              ? const Color(0xFFFBBF24)
                              : i == 3 || i == 4
                              ? const Color(0xFF059669)
                              : const Color(0xFF10B981),
                          weekend: i == 5,
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 14, color: _line),
              const Row(
                children: [
                  Icon(Icons.circle, size: 8, color: Color(0xFF10B981)),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Meta de registro: >70%',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '5 de 7 días sobre objetivo',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: _green,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSafetyProtocol() {
    return Container(
      key: const Key('clinicalSafetyProtocol'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2EE),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, color: _green, size: 17),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Protocolo de Contingencia y Seguridad Clínica',
                  style: TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text.rich(
            TextSpan(
              style: TextStyle(color: _muted, fontSize: 12, height: 1.55),
              children: [
                TextSpan(text: 'Las '),
                TextSpan(
                  text: 'Alertas Rojas',
                  style: TextStyle(color: _red, fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: ' disparan notificación simultánea al terapeuta y pre-aviso silencioso al equipo de guardia Mindjora. Se recomienda abrir slot de evaluación antes de ',
                ),
                TextSpan(
                  text: '24 horas',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ' para mitigar riesgos de descompensación.'),
              ],
            ),
          ),
          SizedBox(height: 9),
          Row(
            children: [
              Icon(Icons.support_agent_rounded, color: _green, size: 16),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Línea de guardia clínica activa: Anexo #402',
                  style: TextStyle(
                    color: _green,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFollowUp() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PageHeading(
          title: 'Seguimiento de pacientes',
          subtitle: 'Tareas terapéuticas, adherencia y próxima acción clínica.',
        ),
        const SizedBox(height: 12),
        _SurfaceCard(
          child: Column(
            children: [
              _FollowUpRow(
                initials: 'KZ',
                patient: 'Karen Lucia Zapata',
                detail: 'Tarea TCC pendiente · 3 días sin registro',
                badge: '32% adherencia',
                color: _amber,
              ),
              const Divider(height: 20, color: _line),
              _FollowUpRow(
                initials: 'JM',
                patient: 'Jaider Mercado',
                detail: 'Check-in nocturno · cita recomendada antes de 24 h',
                badge: 'Prioridad inmediata',
                color: _red,
              ),
              const Divider(height: 20, color: _line),
              _FollowUpRow(
                initials: 'KL',
                patient: 'Karen Lucia Zapata',
                detail: 'Próxima sesión · Terapia Individual TCC',
                badge: 'Sesión 8',
                color: _green,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetrics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PageHeading(
          title: 'Métricas clínicas',
          subtitle: 'Indicadores agregados del panel de pacientes activos.',
        ),
        const SizedBox(height: 12),
        _SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: _LargeMetric(
                      value: '48',
                      label: 'Pacientes activos',
                    ),
                  ),
                  Expanded(
                    child: _LargeMetric(
                      value: '78%',
                      label: 'Estables o mejoría',
                    ),
                  ),
                  Expanded(
                    child: _LargeMetric(
                      value: '74%',
                      label: 'Adherencia promedio',
                    ),
                  ),
                ],
              ),
              const Divider(height: 22, color: _line),
              _buildAdherenceChart(),
              const SizedBox(height: 18),
              const _LegendDot(color: _green, label: 'Mejoría / Estables 78%'),
              const SizedBox(height: 5),
              const _LegendDot(
                color: Color(0xFFF0A51A),
                label: 'En observación 14%',
              ),
              const SizedBox(height: 5),
              const _LegendDot(color: _red, label: 'Intervención 8%'),
            ],
          ),
        ),
      ],
    );
  }
}

enum _AlertSeverity { red, amber }

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    super.key,
    required this.initials,
    required this.patient,
    required this.tag,
    required this.tagColor,
    required this.tagBackground,
    required this.status,
    required this.statusColor,
    required this.severity,
    required this.description,
    this.footer = const [],
    this.metricsLine,
    required this.primaryAction,
    required this.primaryIcon,
    required this.secondaryAction,
    required this.secondaryIcon,
    required this.onPrimaryAction,
    required this.onSecondaryAction,
    this.primaryColor = _blue,
    this.primaryBackground = _blue,
    this.secondaryColor = _ink,
  });

  final String initials;
  final String patient;
  final String tag;
  final Color tagColor;
  final Color tagBackground;
  final String status;
  final Color statusColor;
  final _AlertSeverity severity;
  final TextSpan description;
  final List<_FooterInfo> footer;
  final TextSpan? metricsLine;
  final String primaryAction;
  final IconData primaryIcon;
  final String secondaryAction;
  final IconData secondaryIcon;
  final VoidCallback onPrimaryAction;
  final VoidCallback onSecondaryAction;
  final Color primaryColor;
  final Color primaryBackground;
  final Color secondaryColor;

  @override
  Widget build(BuildContext context) {
    final isRed = severity == _AlertSeverity.red;
    final accent = isRed ? _red : _amber;
    final background = isRed ? _redSoft : _amberSoft;
    final compact = MediaQuery.sizeOf(context).width < 480;
    final patientDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          patient,
          style: const TextStyle(
            color: _ink,
            fontFamily: 'serif',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        _MetricBadge(
          text: '#${initials == 'JM' ? 'JM-1102' : 'KZ-3041'}',
          foreground: _muted,
          background: const Color(0xFFF1F3EF),
        ),
        const SizedBox(height: 5),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Icon(Icons.circle, size: 6, color: statusColor),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .2,
                ),
              ),
            ),
          ],
        ),
      ],
    );
    final patientHeader = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InitialTile(initials: initials, color: accent, background: background),
        const SizedBox(width: 10),
        Expanded(child: patientDetails),
      ],
    );
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) ...[
            patientHeader,
            const SizedBox(height: 7),
            Align(
              alignment: Alignment.centerRight,
              child: _MetricBadge(
                text: tag,
                foreground: tagColor,
                background: tagBackground,
              ),
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InitialTile(
                  initials: initials,
                  color: accent,
                  background: background,
                ),
                const SizedBox(width: 10),
                Expanded(child: patientDetails),
                const SizedBox(width: 6),
                _MetricBadge(
                  text: tag,
                  foreground: tagColor,
                  background: tagBackground,
                ),
              ],
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: background,
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        isRed
                            ? Icons.trending_down_rounded
                            : Icons.warning_amber_rounded,
                        color: accent,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text.rich(
                        description,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
                if (footer.isNotEmpty || metricsLine != null) ...[
                  const Divider(height: 18, color: _line),
                  if (footer.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var index = 0; index < footer.length; index++) ...[
                          if (index > 0) const SizedBox(height: 6),
                          footer[index],
                        ],
                      ],
                    ),
                  if (metricsLine != null)
                    Text.rich(
                      metricsLine!,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: onPrimaryAction,
              style: FilledButton.styleFrom(
                backgroundColor: primaryBackground,
                foregroundColor: primaryColor == _green
                    ? const Color(0xFF166534)
                    : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: primaryBackground == _greenSoft
                      ? const BorderSide(color: Color(0xFF9BD5A4))
                      : BorderSide.none,
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(primaryIcon, size: 17),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      primaryAction,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: onSecondaryAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: secondaryColor,
                backgroundColor: secondaryColor == _muted
                    ? const Color(0xFFF0F1ED)
                    : Colors.white,
                side: const BorderSide(color: _line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(secondaryIcon, size: 17),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      secondaryAction,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterInfo extends StatelessWidget {
  const _FooterInfo({
    required this.icon,
    required this.text,
    this.color = _muted,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: TextStyle(color: color, fontSize: 11, height: 1.3),
          ),
        ),
      ],
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line, width: 1.2),
        borderRadius: BorderRadius.circular(5),
      ),
      child: child,
    );
  }
}

class _InitialTile extends StatelessWidget {
  const _InitialTile({
    required this.initials,
    required this.color,
    required this.background,
  });

  final String initials;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({
    required this.text,
    required this.foreground,
    required this.background,
  });

  final String text;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: foreground.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DistributionTile extends StatelessWidget {
  const _DistributionTile({
    required this.percentage,
    required this.label,
    required this.color,
    required this.background,
  });

  final String percentage;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: color.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            percentage,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: color, fontSize: 9, height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    required this.value,
    required this.label,
    required this.color,
    required this.weekend,
  });

  final int value;
  final String label;
  final Color color;
  final bool weekend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '$value%',
            style: TextStyle(
              color: weekend ? _amber : _green,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: value / 100,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              color: weekend ? _amber : _muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }
}

class _FollowUpRow extends StatelessWidget {
  const _FollowUpRow({
    required this.initials,
    required this.patient,
    required this.detail,
    required this.badge,
    required this.color,
  });

  final String initials;
  final String patient;
  final String detail;
  final String badge;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _InitialTile(
          initials: initials,
          color: color,
          background: color == _red ? _redSoft : _amberSoft,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                patient,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _MetricBadge(
          text: badge,
          foreground: color,
          background: color == _red ? _redSoft : _amberSoft,
        ),
      ],
    );
  }
}

class _LargeMetric extends StatelessWidget {
  const _LargeMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: _green,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 10),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.circle, size: 9, color: color),
        const SizedBox(width: 7),
        Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
      ],
    );
  }
}
