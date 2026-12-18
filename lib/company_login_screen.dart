import 'package:flutter/material.dart';
import 'package:mindjora_clinica/company_dashboard_screen.dart';
import 'package:mindjora_clinica/company_register_screen.dart';
import 'package:mindjora_clinica/company_shared.dart';
import 'package:mindjora_clinica/input_rules.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

// Paleta tomada del diseño de Figma (misma familia que el resto del proyecto).
const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _green = Color(0xFF2F5D4E); // verde del logo "Mindjora"
const _slate = Color(0xFF4A5560); // gris oscuro del botón principal
const _page = Color(0xFFF4F5F2);
const _line = Color(0xFFD3D8D1);

/// Pantalla 1 del portal de empresa: "Acceso de Gestión".
class CompanyLoginScreen extends StatefulWidget {
  const CompanyLoginScreen({
    super.key,
    this.service,
    this.onAuthenticated,
    this.onAdminLogin,
  });

  final CompanyService? service;
  final VoidCallback? onAuthenticated;
  final VoidCallback? onAdminLogin;

  @override
  State<CompanyLoginScreen> createState() => _CompanyLoginScreenState();
}

class _CompanyLoginScreenState extends State<CompanyLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _keepSession = true;
  bool _entrando = false;
  late final CompanyService _service = widget.service ?? CompanyService();

  @override
  void dispose() {
    // Liberar los controladores evita fugas de memoria.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Mensaje flotante reutilizable para las funciones que aún no existen.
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

  Future<void> _submit() async {
    if (_entrando) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _entrando = true);
    final resultado = await _service.iniciarSesion(
      _emailController.text,
      _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _entrando = false);

    if (!resultado.exito) {
      _showNotice(resultado.mensaje ?? 'No pudimos iniciar sesion.');
      return;
    }

    await _service.guardarPreferenciaSesion(_keepSession);
    if (!mounted) return;

    if (widget.onAuthenticated != null) {
      widget.onAuthenticated!();
      return;
    }

    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => CompanyDashboardScreen(
          onLogout: () async {
            await _service.cerrarSesion();
            if (!navigator.mounted) return;
            navigator.pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => const CompanyLoginScreen(),
              ),
            );
          },
        ),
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
                vertical: isNarrow ? 20 : 40,
              ),
              child: Center(
                // En web/tablet el contenido no se estira más de 520 px.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 24),
                      _buildLoginCard(),
                      const SizedBox(height: 16),
                      _buildNewEntityCard(),
                      const SizedBox(height: 16),
                      const _CorporatePrivacyNotice(),
                      const SizedBox(height: 18),
                      _buildFooterLinks(),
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

  // Logo, etiqueta "PORTAL EMPRESA Y PERSONAS", título y subtítulo.
  Widget _buildHeader() {
    return Column(
      children: [
        // Botón de volver: permite regresar al login del psicólogo.
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            tooltip: 'Volver al acceso',
            onPressed: () {
              if (Navigator.of(context).canPop()) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.arrow_back_rounded),
            color: _green,
          ),
        ),
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _line),
          ),
          child: const Icon(Icons.spa_outlined, color: _green, size: 28),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _line),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.business_outlined, size: 13, color: _muted),
              SizedBox(width: 6),
              Text(
                'PORTAL EMPRESA Y PERSONAS',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Mindjora',
          style: TextStyle(
            color: _green,
            fontFamily: 'serif',
            fontSize: 30,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Gestión organizacional de bienestar y salud mental',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 14, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _line, width: 1.3),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Encabezado de la tarjeta con candado a la derecha.
            Container(
              padding: const EdgeInsets.only(bottom: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: _line)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Acceso de Gestión',
                          style: TextStyle(
                            color: _ink,
                            fontFamily: 'serif',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Administración de equipo y programas',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF0EC),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: _line),
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      color: _muted,
                      size: 17,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Correo corporativo'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('companyEmailField'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              // No deja escribir espacios en el correo.
              inputFormatters: InputRules.email,
              decoration: const InputDecoration(
                hintText: 'administracion@empresa.com',
                prefixIcon: Icon(Icons.mail_outline_rounded, size: 19),
              ),
              validator: InputRules.emailValidator(
                'Ingresa tu correo corporativo.',
              ),
            ),
            const SizedBox(height: 16),
            // Etiqueta de contraseña + enlace de recuperación en la misma fila.
            Row(
              children: [
                const Expanded(child: _FieldLabel('Contraseña corporativa')),
                GestureDetector(
                  onTap: () => _showNotice(
                    'La recuperación de acceso estará disponible al conectar '
                    'el servicio de identidad.',
                  ),
                  child: const Text(
                    '¿Olvidó contraseña?',
                    style: TextStyle(
                      color: _green,
                      fontSize: 12,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('companyPasswordField'),
              controller: _passwordController,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: '••••••••••••',
                prefixIcon: const Icon(Icons.key_outlined, size: 19),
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
                    size: 19,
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
            const SizedBox(height: 8),
            // CheckboxListTile da un área táctil cómoda en móvil.
            // Material transparente: el ListTile pinta sus efectos sobre él y
            // no sobre el fondo blanco de la tarjeta.
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: const Key('keepSessionCheckbox'),
                value: _keepSession,
                onChanged: (value) =>
                    setState(() => _keepSession = value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                activeColor: _green,
                title: const Text(
                  'Mantener sesión iniciada en este terminal',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                key: const Key('companyLoginButton'),
                onPressed: _entrando ? null : _submit,
                iconAlignment: IconAlignment.end,
                icon: _entrando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(
                  _entrando ? 'Verificando...' : 'Entrar al panel de gestión',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _slate,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Separador "o acceso federado" con líneas a los lados.
            const Row(
              children: [
                Expanded(child: Divider(color: _line)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'o acceso federado',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ),
                Expanded(child: Divider(color: _line)),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                key: const Key('companySsoButton'),
                onPressed: () => _showNotice(
                  'El ingreso con SSO (SAML / OIDC) estará disponible al '
                  'conectar el proveedor de identidad de la empresa.',
                ),
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Ingreso corporativo SSO (SAML / OIDC)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ink,
                  side: const BorderSide(color: _line),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Abre el formulario "Alta de Empresa" (pantalla 2 del portal de empresa).
  void _openCompanyRegistration() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CompanyRegisterScreen()),
    );
  }

  // Tarjeta "¿Nueva entidad u organización?": ahora es pulsable.
  Widget _buildNewEntityCard() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        key: const Key('newEntityCard'),
        onTap: _openCompanyRegistration,
        borderRadius: BorderRadius.circular(6),
        child: _newEntityCardBody(),
      ),
    );
  }

  // Contenido visual de la tarjeta (ícono, textos y flecha).
  Widget _newEntityCardBody() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _line, width: 1.3),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF0EC),
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Icon(
              Icons.person_add_alt_1_outlined,
              color: _muted,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¿Nueva entidad u organización?',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Solicite enrolamiento institucional con su consultor '
                  'asignado.',
                  style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: _muted),
        ],
      ),
    );
  }

  Widget _buildFooterLinks() {
    TextButton link(String label, String notice) => TextButton(
      onPressed: () => _showNotice(notice),
      style: TextButton.styleFrom(
        foregroundColor: _muted,
        minimumSize: const Size(48, 40),
        textStyle: const TextStyle(fontSize: 11),
      ),
      child: Text(label),
    );

    // Wrap: en pantallas angostas el segundo enlace baja de renglón.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        link(
          'Términos corporativos',
          'Los términos corporativos se publicarán antes del lanzamiento.',
        ),
        const Text('·', style: TextStyle(color: _muted)),
        link(
          'Canal de soporte',
          'El canal de soporte se habilitará al conectar el servicio de '
              'atención.',
        ),
        if (widget.onAdminLogin != null) ...[
          const Text('·', style: TextStyle(color: _muted)),
          TextButton(
            key: const Key('companyAdminLoginButton'),
            onPressed: widget.onAdminLogin,
            style: TextButton.styleFrom(
              foregroundColor: _muted,
              minimumSize: const Size(48, 40),
              textStyle: const TextStyle(fontSize: 11),
            ),
            child: const Text('Acceso administrador'),
          ),
        ],
      ],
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
        color: _ink,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

// Aviso de privacidad con borde punteado (igual que en las otras pantallas).
class _CorporatePrivacyNotice extends StatelessWidget {
  const _CorporatePrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: CompanyDashedBorderPainter(color: _line),
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Text(
          'Privacidad y retención de datos corporativos: pendiente de '
          'verificación humana.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
        ),
      ),
    );
  }
}
