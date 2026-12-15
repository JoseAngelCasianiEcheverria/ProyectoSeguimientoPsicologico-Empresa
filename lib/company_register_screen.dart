import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mindjora_clinica/company_shared.dart';
import 'package:mindjora_clinica/input_rules.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

// Paleta tomada del diseño de Figma (misma que la pantalla de acceso).
const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _green = Color(0xFF2F5D4E);
const _slate = Color(0xFF4A5560);
const _page = Color(0xFFF4F5F2);
const _line = Color(0xFFD3D8D1);
const _errorColor = Color(0xFF9B5D50);

// Límites del selector de licencias (el diseño muestra "10 min." y "300+").
const _minLicenses = 10;
const _maxLicenses = 300;

// Valores de demostración para la estimación operativa.
// Cuando exista el servicio de facturación, estos cálculos vendrán de ahí.
const _pricePerLicenseCop = 150000; // COP por licencia al mes
const _licensesPerPsychologist = 2; // 1 psicólogo atiende a 2 licencias
const _sessionsPerPsychologist = 15; // sesiones estimadas por psicólogo

/// Pantalla 2 del portal de empresa: "Alta de Empresa".
///
/// Valida los campos de forma local. Crear la entidad de verdad requiere
/// conectar el servicio de registro corporativo.
class CompanyRegisterScreen extends StatefulWidget {
  const CompanyRegisterScreen({super.key});

  @override
  State<CompanyRegisterScreen> createState() => _CompanyRegisterScreenState();
}

class _CompanyRegisterScreenState extends State<CompanyRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _sectorController = TextEditingController();
  final _adminNameController = TextEditingController();
  final _adminEmailController = TextEditingController();
  final _adminPhoneController = TextEditingController();
  final _adminPasswordController = TextEditingController();

  // Codigo con entropia: el anio solo no distingue entre empresas.
  late String _companyCode = generarCodigoEmpresa();
  late final _codeController = TextEditingController(text: _companyCode);

  int _licenses = 20; // valor inicial que muestra el diseño
  bool _hidePassword = true;
  bool _creando = false;
  final CompanyService _service = CompanyService();

  @override
  void dispose() {
    // Liberar los controladores evita fugas de memoria.
    _nameController.dispose();
    _taxIdController.dispose();
    _sectorController.dispose();
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _adminPhoneController.dispose();
    _adminPasswordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  // Cálculos derivados del número de licencias.
  int get _psychologists => (_licenses / _licensesPerPsychologist).ceil();
  int get _sessions => _psychologists * _sessionsPerPsychologist;
  int get _monthlyCost => _licenses * _pricePerLicenseCop;

  // Da formato de pesos colombianos: 3000000 -> "$3,000,000 COP".
  String _formatCop(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      // Cada 3 dígitos contando desde la derecha va una coma.
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return '\$${buffer.toString()} COP';
  }

  // Cambia el número de licencias sin salirse de los límites (10 a 300).
  void _setLicenses(int value) {
    var next = value;
    if (next < _minLicenses) next = _minLicenses;
    if (next > _maxLicenses) next = _maxLicenses;
    setState(() => _licenses = next);
  }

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

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _companyCode));
    if (!mounted) return; // evita usar el context si la pantalla ya se cerró
    _showNotice('Código $_companyCode copiado.');
  }

  void _regenerarCodigo() {
    setState(() {
      _companyCode = generarCodigoEmpresa();
      _codeController.text = _companyCode;
    });
  }

  Future<void> _submit() async {
    if (_creando) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _creando = true);
    final codigo = _codeController.text.trim().toUpperCase();
    final resultado = await _service.registrarEmpresa(
      codigo: codigo,
      nombre: _nameController.text.trim(),
      nit: _taxIdController.text.trim(),
      sector: _sectorController.text.trim(),
      telefono: _adminPhoneController.text.trim(),
      cantidad: _licenses,
      nombreAdmin: _adminNameController.text.trim(),
      correoAdmin: _adminEmailController.text.trim(),
      contrasenaAdmin: _adminPasswordController.text,
    );
    if (!mounted) return;
    setState(() => _creando = false);

    if (!resultado.exito) {
      _showNotice(resultado.mensaje ?? 'No pudimos registrar la empresa.');
      return;
    }

    if (resultado.requiereConfirmacion) {
      _showNotice(
        'Cuenta creada. Confirma el correo antes de entrar al panel. '
        'Codigo: $codigo',
      );
      return;
    }

    _showNotice('Empresa creada con el codigo $codigo.');
    Navigator.of(context).pop();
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
                vertical: 20,
              ),
              child: Center(
                // En web/tablet el contenido no se estira más de 640 px.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTopBar(),
                        const SizedBox(height: 18),
                        const Text(
                          'Alta de Empresa',
                          style: TextStyle(
                            color: _ink,
                            fontFamily: 'serif',
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Gestión y registro de colaboradores para atención '
                          'psicológica institucional con trazabilidad.',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildInstitutionalSpace(),
                        const SizedBox(height: 14),
                        _buildEntityCard(),
                        const SizedBox(height: 14),
                        _buildLicensesCard(),
                        const SizedBox(height: 14),
                        _buildAdminCard(),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            key: const Key('createCompanyButton'),
                            onPressed: _creando ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: _slate,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: _muted,
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: Text(
                              _creando
                                  ? 'Creando empresa...'
                                  : 'Crear Entidad y Configurar Licencias',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Al continuar, formalizas el registro de la entidad '
                          'y la asignación inicial de licencias corporativas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Botón de volver a la izquierda y etiqueta "Portal Corporativo / B2B".
  Widget _buildTopBar() {
    return Row(
      children: [
        IconButton.outlined(
          tooltip: 'Volver',
          onPressed: () {
            if (Navigator.of(context).canPop()) Navigator.of(context).pop();
          },
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          style: IconButton.styleFrom(
            foregroundColor: _ink,
            side: const BorderSide(color: _line),
          ),
        ),
        const Spacer(),
        const CompanyTag(label: 'Portal Corporativo / B2B', icon: Icons.business),
      ],
    );
  }

  // Tarjeta "Espacio de Administración Institucional" + aviso de privacidad.
  Widget _buildInstitutionalSpace() {
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _slate,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Espacio de Administración Institucional',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Gestión de nómina corporativa sujeta a protocolos '
                      'clínicos de confidencialidad.',
                      style: TextStyle(
                        color: _muted,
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
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F1),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _line),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'Privacidad y retención de datos: pendiente de '
                    'verificación humana.',
                    style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
                  ),
                ),
                SizedBox(width: 8),
                CompanyTag(label: 'REVISIÓN'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Tarjeta "Identificación de la Entidad".
  Widget _buildEntityCard() {
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            icon: Icons.domain_outlined,
            title: 'Identificación de la Entidad',
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('companyCodeField'),
            label: 'Código Único de Empresa',
            tag: 'Obligatorio',
            controller: _codeController,
            monospace: true,
            inputFormatters: InputRules.organizationCode,
            validator: (value) {
              final texto = (value ?? '').trim().toUpperCase();
              if (texto.isEmpty) return 'El código de empresa es obligatorio.';
              if (!RegExp(r'^[A-Z0-9-]{3,20}$').hasMatch(texto)) {
                return 'Usa de 3 a 20 caracteres: letras, números y guion.';
              }
              return null;
            },
            suffix: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const Key('regenerateCodeButton'),
                  tooltip: 'Generar otro código',
                  onPressed: _regenerarCodigo,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                ),
                IconButton(
                  key: const Key('copyCodeButton'),
                  tooltip: 'Copiar código',
                  onPressed: _copyCode,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Identificador obligatorio para vincular terapeutas y nómina.',
            style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('companyNameField'),
            label: 'Nombre Comercial',
            controller: _nameController,
            hint: 'Ej. InnovaTech Solutions S.A.',
            textInputAction: TextInputAction.next,
            inputFormatters: InputRules.companyName,
            validator: InputRules.companyNameValidator(
              'Ingresa el nombre comercial de la empresa.',
            ),
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('companyRegisterTaxIdField'),
            label: 'RUT / Tax ID / NIF',
            controller: _taxIdController,
            hint: 'Ej. 76.432.890-K',
            textInputAction: TextInputAction.next,
            // Solo letras, números, punto y guion (sin espacios).
            inputFormatters: InputRules.taxId,
            validator: InputRules.taxIdValidator(
              'Ingresa el identificador tributario.',
            ),
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('companySectorField'),
            label: 'Sector y Enfoque Organizacional',
            controller: _sectorController,
            hint: 'Describe las actividades de la empresa y objetivos para '
                'el acompañamiento psicológico corporativo...',
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            inputFormatters: InputRules.longText,
          ),
        ],
      ),
    );
  }

  // Tarjeta "Licencias y Cobertura" con selector y estimación.
  Widget _buildLicensesCard() {
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            icon: Icons.group_add_outlined,
            title: 'Licencias y Cobertura',
            tag: 'Plan Corporativo',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F1),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: _line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'COLABORADORES BENEFICIARIOS',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // El número y la etiqueta usan el espacio libre; si la
                    // etiqueta no cabe, baja de renglón en vez de desbordarse.
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$_licenses',
                            key: const Key('licensesCount'),
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Flexible(
                            child: Padding(
                              padding: EdgeInsets.only(bottom: 3),
                              child: Text(
                                'licencias activas',
                                style: TextStyle(color: _muted, fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Botones − y + (se detienen en los límites).
                    IconButton.outlined(
                      key: const Key('licenseDecrease'),
                      tooltip: 'Quitar una licencia',
                      onPressed: _licenses > _minLicenses
                          ? () => _setLicenses(_licenses - 1)
                          : null,
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      key: const Key('licenseIncrease'),
                      tooltip: 'Agregar una licencia',
                      onPressed: _licenses < _maxLicenses
                          ? () => _setLicenses(_licenses + 1)
                          : null,
                      style: IconButton.styleFrom(backgroundColor: _slate),
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Atajos: 25, 50, 100 y 250+.
                Row(
                  children: [
                    for (final preset in const [25, 50, 100, 250]) ...[
                      Expanded(
                        child: _PresetChip(
                          key: Key('licenseChip-$preset'),
                          label: preset == 250 ? '250+' : '$preset',
                          selected: _licenses == preset,
                          onTap: () => _setLicenses(preset),
                        ),
                      ),
                      if (preset != 250) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _slate,
                    inactiveTrackColor: _line,
                    thumbColor: _slate,
                    overlayColor: _slate.withValues(alpha: 0.12),
                  ),
                  child: Slider(
                    key: const Key('licenseSlider'),
                    value: _licenses.toDouble(),
                    min: _minLicenses.toDouble(),
                    max: _maxLicenses.toDouble(),
                    divisions: _maxLicenses - _minLicenses,
                    onChanged: (value) => _setLicenses(value.round()),
                  ),
                ),
                const Row(
                  children: [
                    Text(
                      '$_minLicenses min.',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                    SizedBox(width: 8),
                    // Expanded + alineado a la derecha: no se desborda.
                    Expanded(
                      child: Text(
                        'Escalado Institucional ($_maxLicenses+)',
                        textAlign: TextAlign.end,
                        style: TextStyle(color: _muted, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildEstimate(),
        ],
      ),
    );
  }

  // Recuadro "Estimación Operativa".
  Widget _buildEstimate() {
    Widget metric(String label, String value, {Key? key}) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F1),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
              const SizedBox(height: 3),
              Text(
                value,
                key: key,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.square_rounded, size: 9, color: _ink),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Estimación Operativa',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'Cálculo Base',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              metric(
                'Psicólogos asignados',
                '$_psychologists Profesionales',
                key: const Key('estimatedPsychologists'),
              ),
              const SizedBox(width: 8),
              metric(
                'Sesiones estimadas',
                '$_sessions Sesiones',
                key: const Key('estimatedSessions'),
              ),
            ],
          ),
          const Divider(height: 22, color: _line),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Estimación mensual:',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ),
              Text(
                _formatCop(_monthlyCost),
                key: const Key('estimatedMonthly'),
                style: const TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Tarjeta "Administrador de Cuenta (RR. HH.)".
  Widget _buildAdminCard() {
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
            icon: Icons.manage_accounts_outlined,
            title: 'Administrador de Cuenta (RR. HH.)',
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('adminNameField'),
            label: 'Nombre y Apellidos',
            controller: _adminNameController,
            hint: 'Ej. Karen Lucia Zapata Castaño',
            textInputAction: TextInputAction.next,
            // Solo letras: no deja escribir números ni símbolos.
            inputFormatters: InputRules.personName,
            validator: InputRules.personNameValidator(
              'Ingresa el nombre del administrador.',
            ),
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('adminEmailField'),
            label: 'Correo Corporativo',
            controller: _adminEmailController,
            hint: 'rh@empresa.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            // No deja escribir espacios en el correo.
            inputFormatters: InputRules.email,
            suffix: const Icon(Icons.mail_outline_rounded, size: 18),
            validator: InputRules.emailValidator(
              'Ingresa el correo corporativo.',
            ),
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('adminPhoneField'),
            label: 'Teléfono Directo de Contacto',
            controller: _adminPhoneController,
            hint: '+57 3011980753',
            keyboardType: TextInputType.phone,
            // Solo deja escribir números, "+" y espacios (no letras).
            inputFormatters: InputRules.phone,
            textInputAction: TextInputAction.next,
            suffix: const Icon(Icons.phone_outlined, size: 18),
            validator: InputRules.phoneValidator,
          ),
          const SizedBox(height: 14),
          _Field(
            fieldKey: const Key('adminPasswordField'),
            label: 'Contraseña de Administración',
            tag: 'Mín. 8 caracteres',
            controller: _adminPasswordController,
            hint: '••••••••••••',
            obscure: _hidePassword,
            textInputAction: TextInputAction.done,
            // Sin espacios; la contraseña debe llevar letras y números.
            inputFormatters: InputRules.password,
            suffix: IconButton(
              tooltip:
                  _hidePassword ? 'Mostrar contraseña' : 'Ocultar contraseña',
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
              ),
            ),
            validator: InputRules.newPasswordValidator,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets pequeños reutilizados en esta pantalla
// ---------------------------------------------------------------------------

// Título de sección con ícono y etiqueta opcional a la derecha.
class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.title, this.tag});

  final IconData icon;
  final String title;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          Icon(icon, color: _muted, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontFamily: 'serif',
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (tag != null) CompanyTag(label: tag!),
        ],
      ),
    );
  }
}

// Botón de atajo para el número de licencias.
class _PresetChip extends StatelessWidget {
  const _PresetChip({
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
      color: selected ? _slate : Colors.white,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: selected ? _slate : _line),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : _ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// Campo de texto con etiqueta arriba (y etiqueta opcional a la derecha).
class _Field extends StatelessWidget {
  const _Field({
    required this.fieldKey,
    required this.label,
    required this.controller,
    this.tag,
    this.hint,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
    this.suffix,
    this.obscure = false,
    this.monospace = false,
    this.maxLines = 1,
  });

  final Key fieldKey;
  final String label;
  final String? tag;
  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  // Filtros de teclado (ej. solo números en el teléfono).
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final Widget? suffix;
  final bool obscure;
  final bool monospace;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1.2]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (tag != null)
              Text(tag!, style: const TextStyle(color: _muted, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: fieldKey,
          controller: controller,
          obscureText: obscure,
          maxLines: obscure ? 1 : maxLines,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textInputAction: textInputAction,
          validator: validator,
          style: TextStyle(
            color: _ink,
            fontSize: 14,
            fontFamily: monospace ? 'monospace' : null,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF98A0A5), fontSize: 13),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            border: border(_line),
            enabledBorder: border(_line),
            focusedBorder: border(_green, 1.5),
            errorBorder: border(_errorColor),
            focusedErrorBorder: border(_errorColor, 1.5),
          ),
        ),
      ],
    );
  }
}
