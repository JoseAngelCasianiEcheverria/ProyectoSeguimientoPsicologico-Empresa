import 'package:flutter/material.dart';
import 'package:mindjora_clinica/company_login_screen.dart';
import 'package:mindjora_clinica/input_rules.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/register_screen.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';
import 'package:mindjora_clinica/shared/avisos.dart';
import 'package:mindjora_clinica/shared/widgets/dashed_rect.dart';
import 'package:mindjora_clinica/theme/app_theme.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MindjoraApp(sesionActiva: await _haySesionDePsicologo()));
}

/// Restaura la sesion guardada, si sigue siendo de un psicologo.
///
/// El limite de tiempo evita que un arranque sin red se quede en el splash
/// nativo: a los 8 segundos se muestra el login.
Future<bool> _haySesionDePsicologo() async {
  try {
    return await AuthService()
        .haySesionDePsicologo()
        .timeout(const Duration(seconds: 8), onTimeout: () => false);
  } catch (_) {
    return false;
  }
}

class MindjoraApp extends StatelessWidget {
  const MindjoraApp({super.key, this.auth, this.sesionActiva = false});

  // Se inyecta en los tests para que el flujo de login no dependa de la red.
  final AuthService? auth;

  /// `true` cuando habia una sesion guardada al abrir la app.
  final bool sesionActiva;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mindjora | Portal clínico',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: sesionActiva
          ? Builder(
              builder: (contexto) => PsychologistHomeScreen(
                onLogout: _cerrarSesion(
                  Navigator.of(contexto),
                  auth ?? AuthService(),
                  auth,
                ),
              ),
            )
          : LoginScreen(auth: auth),
    );
  }
}

/// Cierre de sesion desde el panel: vuelve al login.
///
/// Recibe el [NavigatorState] en vez de usar el `context` del widget porque
/// al cerrar sesion el panel se desmonta y su `context` deja de ser valido.
VoidCallback _cerrarSesion(
  NavigatorState navigator,
  AuthService auth,
  AuthService? authParaLogin,
) {
  return () async {
    await auth.cerrarSesion();
    if (!navigator.mounted) return;
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(auth: authParaLogin),
      ),
    );
  };
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.auth});

  // Se inyecta en los tests para probar el login sin pegarle a la red.
  // Si es `null` se usa el servicio real contra Supabase.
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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showNotice(String message) => mostrarAviso(context, message);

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
          onLogout: _cerrarSesion(navigator, _auth, widget.auth),
        ),
      ),
    );
  }

  /// Pide a Supabase el correo de recuperacion para el correo escrito arriba.
  Future<void> _recuperarAcceso() async {
    final correo = _emailController.text.trim();
    if (correo.isEmpty) {
      _showNotice('Escribe tu correo profesional.');
      return;
    }
    final error = await _auth.recuperarAcceso(correo);
    if (!mounted) return;
    _showNotice(
      error ??
          'Si el correo esta registrado, te enviaremos un enlace para '
              'restablecer la contrasena.',
    );
  }

  void _openRegistration() {    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterScreen(auth: widget.auth),
      ),
    );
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
                          foregroundColor: AppColors.textSecondary,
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
              // No deja escribir espacios en el correo.
              inputFormatters: InputRules.email,
              decoration: const InputDecoration(
                hintText: 'doctor@clinica.es',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: InputRules.emailValidator(
                'Ingresa tu correo profesional.',
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: _FieldLabel('Contraseña')),
                TextButton(
                  onPressed: _recuperarAcceso,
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
                color: AppColors.background,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppColors.border, width: 1.3),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: AppColors.inkBlue,
                    size: 24,
                  ),
                  SizedBox(width: 12),
                  Expanded(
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
                          'Aún no disponible: falta configurar el segundo factor.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8),
                  Switch.adaptive(
                    key: Key('mfaSwitch'),
                    value: false,
                    activeTrackColor: AppColors.inkBlue,
                    onChanged: null,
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
          ClipOval(
            child: Image.asset(
              'assets/images/logo_mindjora_marca.jpg',
              width: 28,
              height: 28,
              fit: BoxFit.cover,
              semanticLabel: 'Mindjora',
            ),
          ),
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
        ClipOval(
          child: Image.asset(
            'assets/images/logo_mindjora_marca.jpg',
            width: iconSize,
            height: iconSize,
            fit: BoxFit.cover,
            semanticLabel: 'Mindjora',
          ),
        ),
        SizedBox(height: isNarrow ? 16 : 24),
        Text(
          'MINDJORA',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.brand,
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
      painter: DashedRectPainter(color: AppColors.border),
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
