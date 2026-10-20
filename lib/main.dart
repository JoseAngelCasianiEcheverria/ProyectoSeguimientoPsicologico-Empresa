import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/register_screen.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';
import 'package:mindjora_clinica/theme/app_theme.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

void main() {
  runApp(const MindjoraApp());
}

class MindjoraApp extends StatelessWidget {
  const MindjoraApp({super.key, this.auth});

  /// Se inyecta en los tests para que el flujo de login no dependa de la red.
  final AuthService? auth;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mindjora | Portal clínico',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: LoginScreen(auth: auth),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.auth});

  /// Se inyecta en los tests para probar el login sin pegarle a la red.
  ///
  /// Si es `null` se usa el servicio real contra Supabase.
  final AuthService? auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  late final AuthService _auth = widget.auth ?? AuthService();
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
          backgroundColor: AppColors.textPrimary,
        ),
      );
  }

  bool _entrando = false;

  /// Intenta iniciar sesion contra Supabase Auth.
  ///
  /// Antes solo comprobaba que los campos no estuvieran vacios y navega. Eso
  /// dejaba entrar con cualquier correo y cualquier contrasena. Ahora la
  /// decision la toma la base: si no hay sesion valida, no se entra.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_entrando) return;

    setState(() => _entrando = true);
    final resultado = await _auth.iniciarSesionComoPsicologo(
      _emailController.text,
      _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _entrando = false);

    if (!resultado.exito) {
      _showNotice(resultado.textoParaUsuario);
      return;
    }

    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PsychologistHomeScreen(
          onLogout: () async {
            await _auth.cerrarSesion();
            // Ojo: aqui NO se puede usar `mounted` de este State. El login ya
            // fue reemplazado por el home, asi que este State esta desmontado
            // y `mounted` siempre seria false: la condicion cortaria el
            // logout y dejaria al usuario atrapado en el panel.
            // El navigator sigue vivo porque el home esta montado sobre el.
            if (!navigator.mounted) return;
            navigator.pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => LoginScreen(auth: widget.auth),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openRegistration() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterScreen(auth: widget.auth),
      ),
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
                      const SizedBox(height: 20),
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
        border: Border.all(color: AppColors.border, width: 1.5),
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
                    foregroundColor: AppColors.textSecondary,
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
                border: Border.all(color: AppColors.border, width: 1.3),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: AppColors.inkBlue,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verificación en dos pasos (2FA)',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Solicitar código por dispositivo autorizado',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    key: const Key('mfaSwitch'),
                    value: _mfaEnabled,
                    activeTrackColor: AppColors.inkBlue,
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
                // Mientras consulta no se puede volver a pulsar: sin esto,
                // dos toques seguidos abren dos sesiones.
                onPressed: _entrando ? null : _submit,
                icon: _entrando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.calendar_month_outlined, size: 22),
                label: Text(
                  _entrando ? 'Verificando...' : 'Acceder al Consultorio',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.inkBlue,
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
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            '¿Aún no dispones de cuenta clínica?',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: _openRegistration,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded, size: 21),
            label: const Text('Solicitar alta de colegiado'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.textSecondary,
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
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.square_rounded, color: AppColors.inkBlue, size: 17),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Acceso Especialista',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontFamily: AppTypography.displayFamily,
                fontSize: isNarrow ? 15 : 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            'Portal Clínico v1.4',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: isNarrow ? 12 : 15,
            ),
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
            border: Border.all(color: AppColors.border, width: 1.5),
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
            fontFamily: AppTypography.displayFamily,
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
              color: AppColors.textSecondary,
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
    return const CustomPaint(
      painter: _DashedBorderPainter(color: AppColors.border),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.policy_outlined,
              color: AppColors.textSecondary,
              size: 20,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                  children: [
                    TextSpan(
                      text: 'Aviso de Tratamiento: ',
                      style: TextStyle(
                        color: AppColors.textPrimary,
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
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
