import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mindjora_clinica/core/enfoques_terapeuticos.dart';
import 'package:mindjora_clinica/input_rules.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';
import 'package:mindjora_clinica/shared/avisos.dart';
import 'package:mindjora_clinica/shared/widgets/app_controls.dart';
import 'package:mindjora_clinica/shared/widgets/dashed_rect.dart';
import 'package:mindjora_clinica/theme/tokens.dart';


enum _PracticeMode { independent, organization }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.auth});

  /// Se inyecta en los tests para no pegarle a la red al registrar.
  final AuthService? auth;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _approaches = enfoquesTerapeuticos;

  final _formKey = GlobalKey<FormState>();
  late final AuthService _auth = widget.auth ?? AuthService();
  final _nameController = TextEditingController();
  final _titleController = TextEditingController();
  final _licenseController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _organizationController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _selectedApproaches = <String>{
    'TCC (Cognitivo-Conductual)',
    'Humanista / Gestalt',
    'Mindfulness & ACT',
  };
  _PracticeMode _practiceMode = _PracticeMode.organization;
  bool _validando = false;
  String? _validatedCode;
  String? _validatedName;
  bool _enviando = false;
  bool _verContrasena = false;
  bool _verConfirmacion = false;

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _licenseController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _organizationController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showNotice(String message) =>
      mostrarAviso(context, message, color: AppColors.textPrimary);

  Future<void> _validarCodigo() async {
    if (_validando) return;
    setState(() => _validando = true);
    final resultado = await _auth.verificarCodigoEmpresa(
      _organizationController.text,
    );
    if (!mounted) return;
    setState(() {
      _validando = false;
      _validatedCode = resultado.valido ? resultado.codigo : null;
      _validatedName = resultado.valido ? resultado.nombre : null;
    });
    _showNotice(
      resultado.valido
          ? 'Empresa verificada: ${resultado.nombre}'
          : resultado.mensaje ?? 'No pudimos verificar el código.',
    );
  }

  Future<void> _submit() async {
    if (_enviando) return;

    final isValid = _formKey.currentState!.validate();
    if (_selectedApproaches.isEmpty) {
      _showNotice('Selecciona al menos un enfoque terapéutico.');
      return;
    }
    if (!isValid) return;

    String? codigoEmpresa;
    if (_practiceMode == _PracticeMode.organization) {
      final validacion = await _auth.verificarCodigoEmpresa(
        _organizationController.text,
      );
      if (!validacion.valido) {
        _showNotice(validacion.mensaje ?? 'No pudimos verificar el código.');
        return;
      }
      codigoEmpresa = validacion.codigo;
      if (!mounted) return;
      setState(() {
        _validatedCode = validacion.codigo;
        _validatedName = validacion.nombre;
      });
    }

    setState(() => _enviando = true);
    final resultado = await _auth.registrarPsicologo(
      nombre: _nameController.text,
      correo: _emailController.text,
      contrasena: _passwordController.text,
      titulo: _titleController.text,
      colegiatura: _licenseController.text,
      telefono: _phoneController.text,
      codigoEmpresa: codigoEmpresa,
      enfoques: _selectedApproaches.toList(growable: false),
    );
    if (!mounted) return;
    setState(() => _enviando = false);

    if (!resultado.exito) {
      _showNotice(resultado.mensaje!);
      return;
    }

    if (resultado.requiereConfirmacion) {
      _showNotice(
        'Cuenta creada. Revisa tu correo para confirmarla. Después, un '
        'administrador validará tu colegiatura.',
      );
      return;
    }

    if (resultado.pendienteDeValidacion) {
      _showNotice(
        'Solicitud registrada. Un administrador validará tu colegiatura antes '
        'de que puedas entrar al portal.',
      );
      return;
    }

    // El proyecto no exige confirmar el correo. La cuenta ya quedo creada,
    // pero se cierra la sesion para que el acceso pase por el login normal.
    await _auth.cerrarSesion();
    if (!mounted) return;
    _showNotice('Cuenta creada. Ya puedes iniciar sesión.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth > 760 ? 32 : 18,
                20,
                constraints.maxWidth > 760 ? 32 : 18,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _RegistrationHeader(),
                        const SizedBox(height: 16),
                        _buildProfessionalDetails(constraints),
                        const SizedBox(height: 12),
                        _buildAccess(),
                        const SizedBox(height: 12),
                        _buildPracticeMode(),
                        const SizedBox(height: 12),
                        _buildApproaches(),
                        const SizedBox(height: 12),
                        const _ReviewNotice(),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            key: const Key('registerSubmitButton'),
                            onPressed: _enviando ? null : _submit,
                            icon: _enviando
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                  ),
                            label: Text(
                              _enviando
                                  ? 'Creando cuenta...'
                                  : 'Registrar y enviar a validación',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.inkBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const _PrivacyNotice(),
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

  Widget _buildProfessionalDetails(BoxConstraints constraints) {
    final horizontalPadding = constraints.maxWidth > 760 ? 48.0 : 32.0;
    final availableWidth = (constraints.maxWidth - horizontalPadding)
        .clamp(0.0, 760.0)
        .toDouble();
    final fieldWidth = availableWidth >= 640 ? (availableWidth - 42) / 2 : null;
    return _RegistrationCard(
      icon: Icons.badge_outlined,
      title: 'Datos Profesionales',
      subtitle: 'Identificación y credenciales clínicas',
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        children: [
          _RegistrationField(
            width: fieldWidth,
            key: const Key('campoNombre'),
            label: 'Nombre completo',
            controller: _nameController,
            hint: 'Lic. nombre Apellido',
            icon: Icons.person_outline_rounded,
            inputFormatters: InputRules.personName,
            validator: InputRules.personNameValidator(
              'Ingresa tu nombre completo.',
            ),
          ),
          _RegistrationField(
            width: fieldWidth,
            key: const Key('campoTitulo'),
            label: 'Título profesional',
            controller: _titleController,
            hint: 'Psicóloga Clínica y de la Salud',
            icon: Icons.workspace_premium_outlined,
            inputFormatters: InputRules.professionalTitle,
            validator: InputRules.professionalTitleValidator(
              'Ingresa tu título profesional.',
            ),
          ),
          _RegistrationField(
            width: fieldWidth,
            key: const Key('campoColegiatura'),
            label: 'N° Colegiatura / Matrícula',
            controller: _licenseController,
            hint: 'CPsP-94812',
            icon: Icons.verified_user_outlined,
            validator: (value) {
              final texto = (value ?? '').trim();
              if (texto.isEmpty) {
                return 'Ingresa tu número de colegiatura o licencia.';
              }
              // Formatos reales: "CPsP-94812", "R-1234", "TPS 5543".
              if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9 .\-]{2,19}$').hasMatch(texto)) {
                return 'La colegiatura solo admite letras, numeros y guiones.';
              }
              return null;
            },
          ),
          _infoMessage(
            icon: Icons.info_outline_rounded,
            text:
                'Se requerirá verificación documental durante la etapa de '
                'revisión técnica.',
          ),
          _RegistrationField(
            width: fieldWidth,
            key: const Key('campoCorreo'),
            label: 'Correo institucional o profesional',
            controller: _emailController,
            hint: 'ejemplo@mindjora.org',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            inputFormatters: InputRules.email,
            validator: InputRules.emailValidator(
              'Ingresa tu correo profesional.',
            ),
          ),
          _RegistrationField(
            width: fieldWidth,
            key: const Key('campoTelefono'),
            label: 'Teléfono de contacto',
            controller: _phoneController,
            hint: '+57 000 0000000',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            // Solo deja escribir números, "+" y espacios (no letras).
            inputFormatters: InputRules.phone,
            validator: (value) {
              final texto = (value ?? '').trim();
              final digitos = texto.replaceAll(RegExp(r'[^0-9]'), '');
              if (digitos.length < 7 || digitos.length > 15) {
                return 'Ingresa un teléfono de contacto válido.';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAccess() {
    return _RegistrationCard(
      icon: Icons.lock_outline_rounded,
      title: 'Acceso al Portal',
      subtitle: 'Credenciales con las que entrarás a tu panel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RegistrationField(
            key: const Key('registerPasswordField'),
            label: 'Contraseña',
            controller: _passwordController,
            hint: 'Mínimo 8 caracteres',
            icon: Icons.lock_outline_rounded,
            obscureText: !_verContrasena,
            suffix: IconButton(
              key: const Key('registerPasswordToggle'),
              onPressed: () =>
                  setState(() => _verContrasena = !_verContrasena),
              tooltip: _verContrasena
                  ? 'Ocultar contraseña'
                  : 'Mostrar contraseña',
              icon: Icon(
                _verContrasena
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
              ),
            ),
            validator: (value) {
              final clave = value ?? '';
              if (clave.length < 8) {
                return 'Usa al menos 8 caracteres.';
              }
              // Una clave de solo letras es facil de adivinar. La
              // comprobacion de contrasenas filtradas la hace Supabase, que
              // todavia esta sin activar.
              if (!RegExp(r'[A-Za-z]').hasMatch(clave) ||
                  !RegExp(r'[0-9]').hasMatch(clave)) {
                return 'Combina letras y numeros.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          _RegistrationField(
            key: const Key('registerConfirmField'),
            label: 'Repetir contraseña',
            controller: _confirmController,
            hint: 'La misma contraseña',
            icon: Icons.lock_reset_rounded,
            obscureText: !_verConfirmacion,
            suffix: IconButton(
              key: const Key('registerConfirmToggle'),
              onPressed: () =>
                  setState(() => _verConfirmacion = !_verConfirmacion),
              tooltip: _verConfirmacion
                  ? 'Ocultar contraseña'
                  : 'Mostrar contraseña',
              icon: Icon(
                _verConfirmacion
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
              ),
            ),
            validator: (value) {
              if (value != _passwordController.text) {
                return 'Las contraseñas no coinciden.';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPracticeMode() {
    return _RegistrationCard(
      icon: Icons.alt_route_rounded,
      title: 'Modalidad de Práctica',
      subtitle: 'Régimen operativo y vinculación institucional',
      child: RadioGroup<_PracticeMode>(
        groupValue: _practiceMode,
        onChanged: (mode) {
          if (mode != null) setState(() => _practiceMode = mode);
        },
        child: Column(
          children: [
            _modeOption(
              mode: _PracticeMode.independent,
              title: 'Psicólogo Independiente',
              description:
                  'Gestión autónoma de agenda y pacientes sin mediación '
                  'corporativa.',
              icon: Icons.person_outline_rounded,
            ),
            const SizedBox(height: 8),
            _modeOption(
              mode: _PracticeMode.organization,
              title: 'Perteneciente a Empresa / Clínica',
              description:
                  'Adscrito a una entidad de salud con licencias y '
                  'coordinación técnica.',
              icon: Icons.apartment_rounded,
            ),
            if (_practiceMode == _PracticeMode.organization) ...[
              const SizedBox(height: 14),
              _RegistrationField(
                key: const Key('organizationCodeField'),
                label: 'Código de Empresa o Institución',
                controller: _organizationController,
                hint: 'RED-SALUD-2024',
                icon: Icons.key_outlined,
                inputFormatters: InputRules.organizationCode,
                validator: InputRules.organizationCodeValidator(
                  'Ingresa el código de tu empresa o clínica.',
                ),
                suffix: TextButton.icon(
                  key: const Key('validateOrganizationCodeButton'),
                  onPressed: _validando ? null : _validarCodigo,
                  icon: const Icon(Icons.sync_rounded, size: 16),
                  label: const Text('Validar'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _infoMessage(
                icon: _validatedCode != null
                    ? Icons.verified_outlined
                    : Icons.hourglass_top_rounded,
                text: _validatedName != null
                    ? 'Empresa verificada: $_validatedName. Código $_validatedCode.'
                    : 'Institución y asignación sujetas a confirmación '
                        'institucional.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _modeOption({
    required _PracticeMode mode,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSelected = _practiceMode == mode;
    return Material(
      color: isSelected ? AppColors.backgroundSoft2 : AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: Key('practiceMode-${mode.name}'),
        onTap: () => setState(() => _practiceMode = mode),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isSelected ? AppColors.inkBlue : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppRadio(
                selected: isSelected,
                onChanged: () => setState(() => _practiceMode = mode),
              ),
              const SizedBox(width: 4),
              Icon(icon, color: AppColors.textSecondary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: const TextStyle(
                          color: AppColors.textSecondaryAlt2,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApproaches() {
    return _RegistrationCard(
      icon: Icons.psychology_alt_outlined,
      title: 'Enfoque Terapéutico',
      subtitle: _selectedApproaches.isEmpty
          ? 'Marcos teóricos aplicados en consulta'
          : '${_selectedApproaches.length} seleccionados',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final approach in _approaches)
            FilterChip(
              key: Key('approach-$approach'),
              label: Text(approach),
              selected: _selectedApproaches.contains(approach),
              showCheckmark: true,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedApproaches.add(approach);
                  } else {
                    _selectedApproaches.remove(approach);
                  }
                });
              },
              selectedColor: AppColors.inkBlue,
              backgroundColor: AppColors.backgroundSoft,
              labelStyle: TextStyle(
                color: _selectedApproaches.contains(approach)
                    ? Colors.white
                    : AppColors.textSecondaryAlt2,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              side: const BorderSide(color: AppColors.border),
              shape: const StadiumBorder(),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
        ],
      ),
    );
  }

  Widget _infoMessage({required IconData icon, required String text}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.inkBlue, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistrationHeader extends StatelessWidget {
  const _RegistrationHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Registro de Psicólogo',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Volver al acceso',
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.arrow_back_rounded),
                color: AppColors.inkBlue,
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Acreditación profesional y configuración de práctica clínica',
            style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 14, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.backgroundSoft,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(icon, color: AppColors.inkBlue, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontFamily: 'serif',
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _RegistrationField extends StatelessWidget {
  const _RegistrationField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    this.width,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.suffix,
    this.obscureText = false,
  });

  final double? width;
  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  // Filtros de teclado (ej. solo números en el teléfono).
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            validator: validator,
            obscureText: obscureText,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: Icon(icon, size: 17),
              suffixIcon: suffix == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: suffix,
                    ),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 48,
                minHeight: 48,
              ),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AppColors.border, width: 1.2),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AppColors.inkBlue, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AppSemanticColors.criticalFg),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: AppSemanticColors.criticalFg),
              ),
            ),
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _ReviewNotice extends StatelessWidget {
  const _ReviewNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.fact_check_outlined, color: AppColors.inkBlue, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revisión de perfil estimada: 24 a 48 horas',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'El expediente entra en cola de revisión profesional antes '
                  'de habilitar disponibilidad de consultas, tras conectar el '
                  'servicio de registro.',
                  style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: DashedRectPainter(color: AppColors.border),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline_rounded, color: AppColors.textSecondaryAlt2, size: 16),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Privacidad y retención de datos: pendiente de verificación humana.',
                style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
