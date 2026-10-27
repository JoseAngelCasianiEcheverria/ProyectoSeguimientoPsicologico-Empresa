import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/company_login_screen.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/register_screen.dart';

const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _blue = Color(0xFF405E78);
const _page = Color(0xFFF4F5F2);
const _line = Color(0xFFD3D8D1);

void main() {
  runApp(const MindjoraApp());
}

class MindjoraApp extends StatelessWidget {
  const MindjoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mindjora | Portal clínico',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _page,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _blue,
          primary: _blue,
          surface: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          prefixIconColor: _muted,
          hintStyle: const TextStyle(color: Color(0xFF98A0A5), fontSize: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: _line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: _line, width: 1.3),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: _blue, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFF9B5D50)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFF9B5D50), width: 1.5),
          ),
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            color: _ink,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            fontFamily: 'serif',
          ),
          bodyMedium: TextStyle(color: _muted, height: 1.5),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _mfaEnabled = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
    if (!_formKey.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PsychologistHomeScreen(
          onLogout: () {
            navigator.pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => const LoginScreen(),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openRegistration() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen()));
  }

  // Abre el acceso de gestión para empresas (pantalla 1 del portal de empresa).
  void _openCompanyLogin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CompanyLoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 20 : 40,
                vertical: isNarrow ? 20 : 40,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LoginPageHeader(isNarrow: isNarrow),
                      SizedBox(height: isNarrow ? 34 : 62),
                      _LoginHero(isNarrow: isNarrow),
                      SizedBox(height: isNarrow ? 28 : 54),
                      _loginCard(isNarrow: isNarrow),
                      const SizedBox(height: 22),
                      _registrationLinkCard(isNarrow: isNarrow),
                      const SizedBox(height: 8),
                      // Enlace discreto hacia el acceso de empresas.
                      TextButton.icon(
                        key: const Key('companyAccessLink'),
                        onPressed: _openCompanyLogin,
                        icon: const Icon(Icons.business_outlined, size: 18),
                        label: const Text('Acceso para empresas'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: _muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const _PrivacyNotice(),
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

  Widget _loginCard({required bool isNarrow}) {
    return Container(
      padding: EdgeInsets.all(isNarrow ? 20 : 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _line, width: 1.5),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _FieldLabel('Correo profesional'),
            const SizedBox(height: 10),
            TextFormField(
              key: const Key('emailField'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'doctor@clinica.es',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Ingresa tu correo profesional.';
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return 'Ingresa un correo válido.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: _FieldLabel('Contraseña')),
                TextButton(
                  onPressed: () => _showNotice(
                    'La recuperación de acceso estará disponible al conectar el servicio de identidad.',
                  ),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    foregroundColor: _muted,
                    textStyle: const TextStyle(
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  child: const Text('Recuperar acceso'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('passwordField'),
              controller: _passwordController,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: '••••••••••••',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _hidePassword
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ingresa tu contraseña.';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F1),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: _line, width: 1.3),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_outlined, color: _blue, size: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verificación en dos pasos (2FA)',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Solicitar código por dispositivo autorizado',
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    key: const Key('mfaSwitch'),
                    value: _mfaEnabled,
                    activeTrackColor: _blue,
                    onChanged: (enabled) {
                      setState(() => _mfaEnabled = enabled);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 58,
              child: FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.calendar_month_outlined, size: 22),
                label: const Text(
                  'Acceder al Consultorio',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _registrationLinkCard({required bool isNarrow}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 16 : 28,
        vertical: isNarrow ? 14 : 24,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _line, width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            '¿Aún no dispones de cuenta clínica?',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 15),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: _openRegistration,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded, size: 21),
            label: const Text('Solicitar alta de colegiado'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: _muted,
              textStyle: const TextStyle(
                fontSize: 16,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginPageHeader extends StatelessWidget {
  const _LoginPageHeader({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.square_rounded, color: _blue, size: 17),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Acceso Especialista',
              style: TextStyle(
                color: _muted,
                fontFamily: 'serif',
                fontSize: isNarrow ? 15 : 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            'Portal Clínico v1.4',
            style: TextStyle(color: _muted, fontSize: isNarrow ? 12 : 15),
          ),
        ],
      ),
    );
  }
}

class _LoginHero extends StatelessWidget {
  const _LoginHero({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    final iconSize = isNarrow ? 74.0 : 94.0;
    return Column(
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _line, width: 1.5),
          ),
          child: Icon(
            Icons.brush_outlined,
            color: const Color(0xFF35665A),
            size: isNarrow ? 38 : 48,
          ),
        ),
        SizedBox(height: isNarrow ? 16 : 24),
        Text(
          'MINDJORA',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF35665A),
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
            fontSize: isNarrow ? 33 : 46,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Text(
            'Portal de gestión para profesionales de la salud mental y terapeutas',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: isNarrow ? 15 : 19,
              height: 1.45,
            ),
          ),
        ),
      ],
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
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.policy_outlined, color: _muted, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(color: _muted, fontSize: 13, height: 1.5),
                  children: [
                    TextSpan(
                      text: 'Aviso de Tratamiento: ',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text:
                          'Privacidad y retención de datos: pendiente de '
                          'verificación humana.',
                    ),
                  ],
                ),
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
      ..strokeWidth = 1.5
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: _ink,
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
