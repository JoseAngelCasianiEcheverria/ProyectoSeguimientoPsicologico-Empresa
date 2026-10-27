import 'package:flutter/material.dart';
import 'package:mindjora_clinica/company_permissions_screen.dart';
import 'package:mindjora_clinica/company_shared.dart';

// Paleta tomada del diseño de Figma (misma que las otras pantallas de empresa).
const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _green = Color(0xFF2F5D4E);
const _page = Color(0xFFF4F5F2);
const _line = Color(0xFFD3D8D1);
const _soft = Color(0xFFEEF0EC);
const _blue = Color(0xFF405E78);

const _months = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

// Periodo que se está consultando en las métricas.
enum _Period { monthly, quarterly }

// Datos de un psicólogo adscrito a la empresa (por ahora ficticios).
class _Psychologist {
  const _Psychologist({
    required this.name,
    required this.initials,
    required this.specialty,
    required this.rating,
    required this.collaborators,
    required this.tag,
    this.preferred = false,
  });

  final String name;
  final String initials;
  final String specialty;
  final String rating;
  final int collaborators;
  final String tag;
  final bool preferred; // la etiqueta "Preferente" va en verde
}

// Los 3 psicólogos que muestra el diseño. Sus colaboradores suman 42,
// igual que las licencias activas.
const _psychologists = [
  _Psychologist(
    name: 'Dra. Camila Rivas',
    initials: 'CR',
    specialty: 'TCC & Manejo Estrés',
    rating: '4.9',
    collaborators: 18,
    tag: 'Preferente',
    preferred: true,
  ),
  _Psychologist(
    name: 'Lic. Mateo Fernández',
    initials: 'MF',
    specialty: 'Burnout & Mindfulness',
    rating: '4.8',
    collaborators: 14,
    tag: 'Online',
  ),
  _Psychologist(
    name: 'Dra. Elena Restrepo',
    initials: 'ER',
    specialty: 'Duelo y Clima Laboral',
    rating: '4.9',
    collaborators: 10,
    tag: 'Híbrido',
  ),
];

/// Pantalla 3 del portal de empresa: panel de gestión (licencias, red de
/// psicólogos y facturación). Todos los datos son ficticios hasta conectar
/// el servicio de métricas corporativas.
class CompanyDashboardScreen extends StatefulWidget {
  const CompanyDashboardScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<CompanyDashboardScreen> createState() => _CompanyDashboardScreenState();
}

class _CompanyDashboardScreenState extends State<CompanyDashboardScreen> {
  _Period _period = _Period.monthly;

  // Licencias del plan (42 usadas de 50 contratadas).
  static const _usedLicenses = 42;
  static const _totalLicenses = 50;

  // Sesiones del mes; en el periodo trimestral se multiplican por 3.
  static const _monthlySessions = 118;
  static const _monthlyQuota = 150;

  bool get _isMonthly => _period == _Period.monthly;
  int get _factor => _isMonthly ? 1 : 3;
  int get _sessions => _monthlySessions * _factor;
  int get _quota => _monthlyQuota * _factor;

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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 16 : 40,
                vertical: 12,
              ),
              child: Center(
                // En web/tablet el contenido no se estira más de 640 px.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 8),
                      const _DemoNotice(),
                      const SizedBox(height: 14),
                      _buildCompanyHeader(),
                      const SizedBox(height: 22),
                      _buildCoverageSection(),
                      const SizedBox(height: 22),
                      _buildNetworkSection(),
                      const SizedBox(height: 22),
                      _buildBillingCard(),
                      const SizedBox(height: 14),
                      _buildGovernanceCard(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Barra superior: marca, etiqueta del portal y cierre de sesión.
  // (El Figma no muestra esta barra; se agrega para poder salir del panel.)
  Widget _buildTopBar() {
    return Row(
      children: [
        // Marca + etiqueta usan el espacio libre; si no caben, se recortan
        // con "..." y el botón de cerrar sesión siempre queda visible.
        Expanded(
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'M',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'serif',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text(
                  'Mindjora',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _green,
                    fontFamily: 'serif',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Flexible(child: CompanyTag(label: 'PORTAL EMPRESA')),
            ],
          ),
        ),
        IconButton(
          key: const Key('companyLogoutButton'),
          tooltip: 'Cerrar sesión',
          onPressed: () {
            if (widget.onLogout != null) {
              widget.onLogout!();
            } else {
              _showNotice('La autenticación aún no está conectada.');
            }
          },
          icon: const Icon(Icons.logout_rounded, color: _green),
        ),
      ],
    );
  }

  // Tarjeta con el nombre de la empresa y el selector de periodo.
  Widget _buildCompanyHeader() {
    final now = DateTime.now();
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'InnovTech Solutions S.A.',
                      style: TextStyle(
                        color: _ink,
                        fontFamily: 'serif',
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const CompanyTag(
                      label: 'Plan Bienestar Pro Activo',
                      color: _green,
                      dot: true,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'ID: EMP-SALUD-${now.year} • Sede Central',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _soft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.apartment, color: _ink, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Mes actual + interruptor Mensual / Trimestral.
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F1),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: _line),
            ),
            // Wrap: en pantallas angostas el interruptor baja de renglón.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 6,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 17,
                        color: _ink,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_months[now.month - 1]} ${now.year}',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PeriodButton(
                      key: const Key('periodMonthly'),
                      label: 'Mensual',
                      selected: _isMonthly,
                      onTap: () => setState(() => _period = _Period.monthly),
                    ),
                    const SizedBox(width: 4),
                    _PeriodButton(
                      key: const Key('periodQuarterly'),
                      label: 'Trimestral',
                      selected: !_isMonthly,
                      onTap: () =>
                          setState(() => _period = _Period.quarterly),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // "Licencias & Cobertura": 4 métricas y 2 botones de acción.
  Widget _buildCoverageSection() {
    final adoption = (_usedLicenses / _totalLicenses * 100).round();
    final available = _quota - _sessions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: _SectionTitle(
                title: 'Licencias & Cobertura',
                subtitle: 'Monitoreo continuo de salud organizacional',
              ),
            ),
            TextButton.icon(
              key: const Key('refreshMetricsButton'),
              onPressed: () => _showNotice(
                'La actualización en vivo estará disponible al conectar el '
                'servicio de métricas corporativas.',
              ),
              icon: const Icon(Icons.sync_rounded, size: 16),
              label: const Text('Actualizar'),
              style: TextButton.styleFrom(
                foregroundColor: _green,
                minimumSize: const Size(48, 40),
                textStyle: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Licencias Activas',
                icon: Icons.badge_outlined,
                iconColor: _ink,
                iconBackground: _soft,
                value: '$_usedLicenses',
                valueKey: const Key('activeLicensesValue'),
                suffix: ' / $_totalLicenses emp.',
                progress: _usedLicenses / _totalLicenses,
                footnote: '$adoption% adopción',
                footnoteIcon: Icons.trending_up_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: _isMonthly ? 'Sesiones Mes' : 'Sesiones Trim.',
                icon: Icons.event_available_outlined,
                iconColor: _ink,
                iconBackground: _soft,
                value: '$_sessions',
                valueKey: const Key('sessionsValue'),
                suffix: ' / $_quota cupos',
                progress: _sessions / _quota,
                footnote: '$available disponibles',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Adherencia',
                icon: Icons.check_circle_outline_rounded,
                iconColor: _green,
                iconBackground: Color(0xFFDDEAE3),
                value: '91%',
                footnote: 'Cero cancelaciones tardías reportadas',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'Ahorro Red',
                icon: Icons.savings_outlined,
                iconColor: _blue,
                iconBackground: Color(0xFFDDE6EE),
                value: '\$1,420',
                footnote: 'USD vs tarifa retail privada',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                key: const Key('assignLicensesButton'),
                label: 'Asignar Licencias',
                icon: Icons.person_add_alt_1_outlined,
                filled: true,
                onPressed: () => _showNotice(
                  'La asignación de licencias estará disponible al conectar '
                  'la nómina de la empresa.',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionButton(
                key: const Key('managePayrollButton'),
                label: 'Gestionar Nómina',
                icon: Icons.groups_outlined,
                filled: false,
                onPressed: () => _showNotice(
                  'La gestión de nómina estará disponible al conectar el '
                  'servicio de recursos humanos.',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // "Psicólogos Adscritos": tres tarjetas y el botón de ver la red completa.
  Widget _buildNetworkSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(child: _SectionTitle(title: 'Psicólogos Adscritos')),
            CompanyTag(label: '4 activos'),
            SizedBox(width: 6),
            CompanyTag(label: 'Convenio B2B'),
          ],
        ),
        const SizedBox(height: 12),
        for (final psychologist in _psychologists) ...[
          _PsychologistTile(psychologist: psychologist),
          const SizedBox(height: 8),
        ],
        SizedBox(
          height: 46,
          child: OutlinedButton(
            key: const Key('viewFullNetworkButton'),
            onPressed: () => _showNotice(
              'La red completa y su disponibilidad se mostrarán al conectar '
              'la agenda de los psicólogos.',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: _green,
              side: const BorderSide(color: _line),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    'Ver Red Completa y Disponibilidad (4)',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // "Facturación Corporativa": próximo cobro y descargas.
  Widget _buildBillingCard() {
    // El próximo cobro es el día 1 del mes siguiente.
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1, 1);
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: _SectionTitle(
                  title: 'Facturación Corporativa',
                  subtitle:
                      'Suscripción B2B con débito empresarial automático',
                ),
              ),
              const SizedBox(width: 8),
              const CompanyTag(
                label: 'Al día',
                color: _green,
                icon: Icons.check_rounded,
              ),
              const SizedBox(width: 6),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _soft,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(
                  Icons.credit_card_outlined,
                  size: 17,
                  color: _ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F1),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: _line),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Próximo cobro estipulado',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ),
                    Text(
                      '1 de ${_months[next.month - 1]}, ${next.year}',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    Text(
                      'Total estimado:',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    SizedBox(width: 8),
                    // FittedBox: si la cifra no cabe, se reduce en vez de
                    // desbordarse.
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '\$3,000,000 COP',
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 6),
                              Text(
                                '(\$780 USD)',
                                style: TextStyle(color: _muted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: OutlinedButton(
              key: const Key('downloadReportButton'),
              onPressed: () => _showNotice(
                'El reporte anónimo (HIPAA) se podrá descargar al conectar el '
                'servicio de reportes.',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _ink,
                side: const BorderSide(color: _line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shield_outlined, size: 17),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Descargar Reporte Anónimo (HIPAA)',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.download_rounded, size: 17),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            key: const Key('downloadInvoiceButton'),
            onPressed: () => _showNotice(
              'Las facturas electrónicas estarán disponibles al conectar el '
              'servicio de facturación.',
            ),
            icon: const Icon(Icons.description_outlined, size: 16),
            label: const Text(
              'Descargar última factura electrónica (.PDF & .XML)',
              textAlign: TextAlign.center,
            ),
            style: TextButton.styleFrom(
              foregroundColor: _muted,
              minimumSize: const Size(48, 44),
              textStyle: const TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  // Tarjeta de gobernanza: enlaza con la matriz de permisos (pantalla 4).
  Widget _buildGovernanceCard() {
    return CompanyCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.admin_panel_settings_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Flexible(
                      child: Text(
                        'GOBERNANZA & CUMPLIMIENTO',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _green,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.verified_outlined, size: 13, color: _green),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Matriz de Permisos Dinámicos',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Control granular de acceso administrativo (OPER 1 / OPER 2) '
                  'con auditoría inmutable.',
                  style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  key: const Key('permissionMatrixLink'),
                  // Abre la pantalla 4: Matriz Dinámica de Permisos.
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CompanyPermissionsScreen(),
                    ),
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                  label: const Text('Configurar matriz de acceso'),
                  style: TextButton.styleFrom(
                    foregroundColor: _ink,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 40),
                    alignment: Alignment.centerLeft,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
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

// ---------------------------------------------------------------------------
// Widgets pequeños de esta pantalla
// ---------------------------------------------------------------------------

// Aviso de que los datos son de demostración (igual que en el panel del
// psicólogo).
class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('companyDemoNotice'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: _soft,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: _green, size: 16),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Vista de demostración · Los datos de la empresa no están '
              'conectados.',
              style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// Título de sección en serif con subtítulo opcional.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontFamily: 'serif',
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
        ],
      ],
    );
  }
}

// Botón del interruptor Mensual / Trimestral.
class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: selected ? _line : Colors.transparent),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? _ink : _muted,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

// Tarjeta de una métrica: título, valor, barra de progreso opcional y nota.
class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.value,
    required this.footnote,
    this.valueKey,
    this.suffix,
    this.progress,
    this.footnoteIcon,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String value;
  final Key? valueKey;
  final String? suffix;
  final double? progress;
  final String footnote;
  final IconData? footnoteIcon;

  @override
  Widget build(BuildContext context) {
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // FittedBox: el valor y su unidad se reducen un poco si la tarjeta es
          // muy angosta, en lugar de desbordarse.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  key: valueKey,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (suffix != null)
                  Text(
                    suffix!,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
              ],
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: _green,
                backgroundColor: _line,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (footnoteIcon != null) ...[
                Icon(footnoteIcon, size: 14, color: _muted),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  footnote,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Botón de acción principal (relleno) o secundario (suave).
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : _ink;
    // El texto va dentro de un Flexible para que haga salto de línea en
    // pantallas angostas en lugar de desbordarse.
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(5));
    return SizedBox(
      height: 54,
      child: filled
          ? FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: foreground,
                shape: shape,
              ),
              child: content,
            )
          : FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: _soft,
                foregroundColor: foreground,
                shape: shape,
              ),
              child: content,
            ),
    );
  }
}

// Tarjeta de un psicólogo adscrito, con avatar de iniciales y punto verde.
class _PsychologistTile extends StatelessWidget {
  const _PsychologistTile({required this.psychologist});

  final _Psychologist psychologist;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: _soft,
                child: Text(
                  psychologist.initials,
                  style: const TextStyle(
                    color: _green,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E9B6B),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  psychologist.name,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  psychologist.specialty,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 14, color: _ink),
                    const SizedBox(width: 2),
                    Text(
                      psychologist.rating,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Text(
                      '  •  ',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    Flexible(
                      child: Text(
                        '${psychologist.collaborators} colaboradores',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _green, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          CompanyTag(
            label: psychologist.tag,
            color: psychologist.preferred ? _green : _muted,
          ),
        ],
      ),
    );
  }
}
