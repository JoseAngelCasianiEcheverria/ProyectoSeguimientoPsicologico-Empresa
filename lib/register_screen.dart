import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mindjora_clinica/input_rules.dart';

const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _teal = Color(0xFF405E78);
const _page = Color(0xFFF4F5F2);
const _line = Color(0xFFD3D8D1);

enum _PracticeMode { independent, organization }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _approaches = [
    'TCC (Cognitivo-Conductual)',
    'Humanista / Gestalt',
    'Sistémica Familiar',
    'Mindfulness & ACT',
    'Psicodinámica Breve',
    'EMDR / Trauma',
    'Neuropsicología',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _titleController = TextEditingController();
  final _licenseController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _organizationController = TextEditingController();
  final _selectedApproaches = <String>{
    'TCC (Cognitivo-Conductual)',
    'Humanista / Gestalt',
    'Mindfulness & ACT',
  };
  _PracticeMode _practiceMode = _PracticeMode.organization;

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _licenseController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _organizationController.dispose();
    super.dispose();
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

  void _submit() {
    final isValid = _formKey.currentState!.validate();
    if (_selectedApproaches.isEmpty) {
      _showNotice('Selecciona al menos un enfoque terapéutico.');
      return;
    }
    if (!isValid) return;

    _showNotice(
      'Perfil completo en este dispositivo. Para enviar los datos y verificar '
      'tu perfil, falta conectar el servicio seguro de registro.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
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
                            onPressed: _submit,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Registrar y enviar a validación',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: _teal,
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
            label: 'Nombre completo',
            controller: _nameController,
            hint: 'Lic. Yani Casiani',
            icon: Icons.person_outline_rounded,
            inputFormatters: InputRules.personName,
            validator: InputRules.personNameValidator(
              'Ingresa tu nombre completo.',
            ),
          ),
          _RegistrationField(
            width: fieldWidth,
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
            label: 'N° Colegiatura / Matrícula',
            controller: _licenseController,
            hint: 'CPsP-94812',
            icon: Icons.verified_user_outlined,
            inputFormatters: InputRules.licenseNumber,
            validator: InputRules.licenseNumberValidator(
              'Ingresa tu número de colegiatura o licencia.',
            ),
          ),
          _infoMessage(
            icon: Icons.info_outline_rounded,
            text:
                'Se requerirá verificación documental durante la etapa de '
                'revisión técnica.',
          ),
          _RegistrationField(
            width: fieldWidth,
            label: 'Correo institucional o profesional',
            controller: _emailController,
            hint: 'y.casiani@saludintegral.org',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            inputFormatters: InputRules.email,
            validator: InputRules.emailValidator(
              'Ingresa tu correo profesional.',
            ),
          ),
          _RegistrationField(
            width: fieldWidth,
            label: 'Teléfono de contacto',
            controller: _phoneController,
            hint: '+51 900 000 000',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            // Solo deja escribir números, "+" y espacios (no letras).
            inputFormatters: InputRules.phone,
            validator: InputRules.phoneValidator,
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
                  onPressed: () => _showNotice(
                    'La verificación requiere conectarse al registro institucional.',
                  ),
                  icon: const Icon(Icons.sync_rounded, size: 16),
                  label: const Text('Validar'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: _ink,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _infoMessage(
                icon: Icons.hourglass_top_rounded,
                text:
                    'Institución y asignación sujetas a confirmación '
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
      color: isSelected ? const Color(0xFFF0F3F6) : const Color(0xFFF3F4F1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: Key('practiceMode-${mode.name}'),
        onTap: () => setState(() => _practiceMode = mode),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isSelected ? _teal : _line,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Radio<_PracticeMode>(value: mode, activeColor: _teal),
              const SizedBox(width: 4),
              Icon(icon, color: const Color(0xFF59727A), size: 18),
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
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: const TextStyle(
                          color: _muted,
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
              selectedColor: _teal,
              backgroundColor: const Color(0xFFEEF0EC),
              labelStyle: TextStyle(
                color: _selectedApproaches.contains(approach)
                    ? Colors.white
                    : _muted,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              side: const BorderSide(color: _line),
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
        color: const Color(0xFFEEF0EC),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _teal, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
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
        border: Border(bottom: BorderSide(color: _line, width: 1.2)),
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
                    color: _ink,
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
                color: _teal,
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Acreditación profesional y configuración de práctica clínica',
            style: TextStyle(color: _muted, fontSize: 14, height: 1.45),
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
        border: Border.all(color: _line, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF0EC),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(icon, color: _teal, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: _ink,
                          fontFamily: 'serif',
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(color: _muted, fontSize: 12),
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
              color: _ink,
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
                borderSide: const BorderSide(color: _line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: _line, width: 1.2),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: _teal, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Color(0xFF9B5D50)),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Color(0xFF9B5D50)),
              ),
            ),
            style: const TextStyle(color: _ink, fontSize: 14),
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
        color: const Color(0xFFEEF0EC),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _line),
      ),
      child: const Row(
        children: [
          Icon(Icons.fact_check_outlined, color: _teal, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revisión de perfil estimada: 24 a 48 horas',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'El expediente entra en cola de revisión profesional antes '
                  'de habilitar disponibilidad de consultas, tras conectar el '
                  'servicio de registro.',
                  style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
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
    return CustomPaint(
      painter: _DashedBorderPainter(color: _line),
      child: const Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline_rounded, color: _muted, size: 16),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Privacidad y retención de datos: pendiente de verificación humana.',
                style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    const dashLength = 5.0;
    const gapLength = 4.0;

    for (var x = 0.0; x < size.width; x += dashLength + gapLength) {
      final endX = math.min(x + dashLength, size.width);
      canvas
        ..drawLine(Offset(x, 0), Offset(endX, 0), paint)
        ..drawLine(Offset(x, size.height), Offset(endX, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += dashLength + gapLength) {
      final endY = math.min(y + dashLength, size.height);
      canvas
        ..drawLine(Offset(0, y), Offset(0, endY), paint)
        ..drawLine(Offset(size.width, y), Offset(size.width, endY), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
