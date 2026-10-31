import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindjora_clinica/company_dashboard_screen.dart';
import 'package:mindjora_clinica/company_login_screen.dart';
import 'package:mindjora_clinica/company_permissions_screen.dart';
import 'package:mindjora_clinica/company_register_screen.dart';
import 'package:mindjora_clinica/main.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/register_screen.dart';

void main() {
  _companyLoginTests();
  _companyRegisterTests();
  _companyDashboardTests();
  _companyPermissionsTests();

  testWidgets('renders the Mindjora clinical sign-in screen', (tester) async {
    await _setViewport(tester);
    await tester.pumpWidget(const MindjoraApp());

    expect(find.text('MINDJORA'), findsOneWidget);
    expect(find.text('Acceso Especialista'), findsOneWidget);
    expect(find.text('Portal Clínico v1.4'), findsOneWidget);
    expect(find.text('Correo profesional'), findsOneWidget);
    expect(find.text('Verificación en dos pasos (2FA)'), findsOneWidget);
    expect(find.text('Acceder al Consultorio'), findsOneWidget);
  });

  testWidgets('login header and two-factor panel fit a narrow mobile screen', (
    tester,
  ) async {
    await _setViewport(tester, width: 360, height: 800);
    await tester.pumpWidget(const MindjoraApp());

    expect(find.text('Acceso Especialista'), findsOneWidget);
    expect(find.text('Verificación en dos pasos (2FA)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('valid credentials open the psychologist home screen', (
    tester,
  ) async {
    await _setViewport(tester);
    await tester.pumpWidget(const MindjoraApp());
    final submitButton = find.widgetWithText(
      FilledButton,
      'Acceder al Consultorio',
    );

    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pump();

    expect(find.text('Ingresa tu correo profesional.'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('emailField')));
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'clinica@test.com',
    );
    await tester.enterText(find.byKey(const Key('passwordField')), 'segura123');
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsOneWidget);
    expect(find.text('Agenda de Consulta'), findsOneWidget);
    expect(find.byKey(const Key('demoDataNotice')), findsOneWidget);

    await tester.tap(find.byTooltip('Perfil de la doctora'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('shows and hides the password', (tester) async {
    await _setViewport(tester);
    await tester.pumpWidget(const MindjoraApp());

    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    final showPassword = find.byTooltip('Mostrar contraseña');
    await tester.ensureVisible(showPassword);
    await tester.pumpAndSettle();
    await tester.tap(showPassword);
    await tester.pump();

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    final passwordInput = find.descendant(
      of: find.byKey(const Key('passwordField')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(passwordInput).obscureText, isFalse);
  });

  testWidgets('registration link opens the psychologist registration form', (
    tester,
  ) async {
    await _setViewport(tester);
    await tester.pumpWidget(const MindjoraApp());
    final registerLink = find.text('Solicitar alta de colegiado');

    await tester.ensureVisible(registerLink);
    await tester.tap(registerLink);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('Registro de Psicólogo'), findsOneWidget);
    expect(find.text('Datos Profesionales'), findsOneWidget);
    expect(find.text('Modalidad de Práctica'), findsOneWidget);
    expect(find.text('Enfoque Terapéutico'), findsOneWidget);
    expect(find.text('Código de Empresa o Institución'), findsOneWidget);
    expect(
      find.text('Revisión de perfil estimada: 24 a 48 horas'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Volver al acceso'));
    await tester.pumpAndSettle();
    expect(find.text('Acceso Especialista'), findsOneWidget);
  });

  testWidgets('registration requires professional credentials', (tester) async {
    await _setViewport(tester, width: 900, height: 1500);

    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    final submit = find.byKey(const Key('registerSubmitButton'));

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Ingresa tu nombre completo.'), findsOneWidget);
    expect(find.text('Ingresa tu correo profesional.'), findsOneWidget);
    expect(
      find.text('Ingresa el código de tu empresa o clínica.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('practiceMode-independent')));
    await tester.pump();

    expect(find.byKey(const Key('organizationCodeField')), findsNothing);
  });

  testWidgets('registration layout adapts to a phone-width screen', (
    tester,
  ) async {
    await _setViewport(tester, width: 390, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

    expect(find.text('Registro de Psicólogo'), findsOneWidget);
    expect(find.text('Código de Empresa o Institución'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('psychologist phone field only accepts numbers', (tester) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    // Este campo no tiene Key: se busca por su texto de ayuda (hint).
    final phone = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == '+51 900 000 000',
    );

    await tester.ensureVisible(phone);
    await tester.enterText(phone, 'abc+57 301xyz1980753');
    await tester.pump();
    expect(find.text('+57 3011980753'), findsOneWidget);
    expect(find.text('abc+57 301xyz1980753'), findsNothing);
  });

  testWidgets('psychologist home shows appointments and switches sections', (
    tester,
  ) async {
    await _setViewport(tester, width: 390, height: 844);
    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));

    expect(find.text('Dra. Yani Casiani'), findsOneWidget);
    expect(find.text('Próxima consulta'), findsOneWidget);
    expect(find.text('Laura Méndez'), findsNWidgets(2));
    expect(find.text('Ingresar a Sala Virtual'), findsOneWidget);
    expect(find.text('Alertas clínicas recientes'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Pacientes'));
    await tester.pumpAndSettle();
    expect(find.text('Tu directorio clínico'), findsOneWidget);
    expect(
      find.text(
        'La información de pacientes aparecerá cuando conectes tu cuenta profesional.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Agenda de hoy'), findsOneWidget);
  });

  testWidgets('selecting another day updates the agenda cards', (tester) async {
    await _setViewport(tester, width: 430, height: 1000);
    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));

    expect(find.text('María López'), findsOneWidget);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await tester.tap(find.byKey(Key('day-${tomorrow.day}')));
    await tester.pumpAndSettle();

    expect(find.text('Cita disponible'), findsNWidgets(2));
    expect(find.text('3 citas'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

void _companyLoginTests() {
  testWidgets('company access link opens the management login', (tester) async {
    await _setViewport(tester);
    await tester.pumpWidget(const MindjoraApp());
    final link = find.byKey(const Key('companyAccessLink'));

    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.byType(CompanyLoginScreen), findsOneWidget);
    expect(find.text('Acceso de Gestión'), findsOneWidget);
    expect(find.text('Entrar al panel de gestión'), findsOneWidget);
    expect(find.text('Ingreso corporativo SSO (SAML / OIDC)'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver al acceso'));
    await tester.pumpAndSettle();
    expect(find.text('Acceso Especialista'), findsOneWidget);
  });

  testWidgets('company login validates its fields', (tester) async {
    await _setViewport(tester, width: 390, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyLoginScreen()));
    final submit = find.byKey(const Key('companyLoginButton'));

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();

    expect(find.text('Ingresa el identificador de tu empresa.'), findsOneWidget);
    expect(find.text('Ingresa tu correo corporativo.'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _companyRegisterTests() {
  testWidgets('new entity card opens the company registration form', (
    tester,
  ) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyLoginScreen()));
    final card = find.byKey(const Key('newEntityCard'));

    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.byType(CompanyRegisterScreen), findsOneWidget);
    expect(find.text('Alta de Empresa'), findsOneWidget);
    expect(find.text('Identificación de la Entidad'), findsOneWidget);
    expect(find.text('Licencias y Cobertura'), findsOneWidget);
    expect(find.text('Administrador de Cuenta (RR. HH.)'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Acceso de Gestión'), findsOneWidget);
  });

  testWidgets('company registration requires entity and admin data', (
    tester,
  ) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyRegisterScreen()));
    final submit = find.byKey(const Key('createCompanyButton'));

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      find.text('Ingresa el nombre comercial de la empresa.'),
      findsOneWidget,
    );
    expect(find.text('Ingresa el identificador tributario.'), findsOneWidget);
    expect(find.text('Ingresa el nombre del administrador.'), findsOneWidget);
    expect(find.text('Ingresa el correo corporativo.'), findsOneWidget);
    expect(
      find.text('Ingresa un teléfono de contacto válido.'),
      findsOneWidget,
    );
    expect(
      find.text('Ingresa una contraseña de administración.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('company phone field only accepts numbers', (tester) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyRegisterScreen()));
    final phone = find.byKey(const Key('adminPhoneField'));

    // Las letras se descartan; los números, "+" y espacios se conservan.
    await tester.ensureVisible(phone);
    await tester.enterText(phone, 'abc+57 301xyz1980753');
    await tester.pump();
    // Se lee el texto escrito en el campo (el hint puede ser igual al valor).
    final typed = tester
        .widget<TextField>(
          find.descendant(of: phone, matching: find.byType(TextField)),
        )
        .controller!
        .text;
    expect(typed, '+57 3011980753');
  });

  testWidgets('company fields only accept the data type they ask for', (
    tester,
  ) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyRegisterScreen()));

    Future<void> type(String key, String text) async {
      final field = find.byKey(Key(key));
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
      await tester.pump();
    }

    String valueOf(String key) => tester
        .widget<TextField>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(TextField),
          ),
        )
        .controller!
        .text;

    // Nombre: se descartan los números y símbolos.
    await type('adminNameField', 'Karen 123 Zapata@#');
    expect(valueOf('adminNameField'), 'Karen  Zapata');

    // Correo: no admite espacios.
    await type('adminEmailField', 'rh @ empresa.com');
    expect(valueOf('adminEmailField'), 'rh@empresa.com');

    // Identificador tributario: sin espacios ni símbolos y en mayúsculas.
    await type('companyRegisterTaxIdField', 'ent 042 !k');
    expect(valueOf('companyRegisterTaxIdField'), 'ENT042K');

    // Contraseña: sin espacios.
    await type('adminPasswordField', 'clave 1234');
    expect(valueOf('adminPasswordField'), 'clave1234');
  });

  testWidgets('company registration rejects values with a wrong format', (
    tester,
  ) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyRegisterScreen()));

    Future<void> type(String key, String text) async {
      final field = find.byKey(Key(key));
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
    }

    await type('companyNameField', 'Mi Empresa SA');
    await type('companyRegisterTaxIdField', 'ABCDE'); // sin números
    await type('adminNameField', 'Karen'); // falta el apellido
    await type('adminEmailField', 'rh@empresa'); // sin extensión
    await type('adminPhoneField', '123'); // muy corto
    await type('adminPasswordField', 'solo letras'); // sin números

    // Se quita el foco del último campo: si queda activo, la pantalla se
    // vuelve a desplazar hacia él y el botón sale del área visible.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    final submit = find.byKey(const Key('createCompanyButton'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      find.text('Ingresa un identificador válido (letras, números y guiones).'),
      findsOneWidget,
    );
    expect(
      find.text('Escribe nombre y apellido, solo con letras.'),
      findsOneWidget,
    );
    expect(find.text('Ingresa un correo válido.'), findsOneWidget);
    expect(
      find.text('Ingresa un teléfono de contacto válido.'),
      findsOneWidget,
    );
    expect(find.text('Incluye letras y números.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('license selector updates the monthly estimate', (tester) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyRegisterScreen()));

    // Valores iniciales del diseño: 20 licencias.
    expect(find.text('10 Profesionales'), findsOneWidget);
    expect(find.text('150 Sesiones'), findsOneWidget);
    expect(find.text('\$3,000,000 COP'), findsOneWidget);

    final chip50 = find.byKey(const Key('licenseChip-50'));
    await tester.ensureVisible(chip50);
    await tester.tap(chip50);
    await tester.pumpAndSettle();

    expect(find.text('25 Profesionales'), findsOneWidget);
    expect(find.text('375 Sesiones'), findsOneWidget);
    expect(find.text('\$7,500,000 COP'), findsOneWidget);

    // El botón + suma una licencia (51 -> 26 profesionales).
    final plus = find.byKey(const Key('licenseIncrease'));
    await tester.ensureVisible(plus);
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(find.text('51'), findsOneWidget);
    expect(find.text('26 Profesionales'), findsOneWidget);
  });
}

void _companyDashboardTests() {
  testWidgets('valid company credentials open the dashboard and log out', (
    tester,
  ) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyLoginScreen()));

    await tester.ensureVisible(find.byKey(const Key('companyTaxIdField')));
    await tester.enterText(
      find.byKey(const Key('companyTaxIdField')),
      'ENT-042',
    );
    await tester.enterText(
      find.byKey(const Key('companyEmailField')),
      'rh@empresa.com',
    );
    await tester.enterText(
      find.byKey(const Key('companyPasswordField')),
      'segura1234',
    );
    final submit = find.byKey(const Key('companyLoginButton'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.byType(CompanyDashboardScreen), findsOneWidget);
    expect(find.text('InnovTech Solutions S.A.'), findsOneWidget);
    expect(find.byKey(const Key('companyDemoNotice')), findsOneWidget);

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.byType(CompanyLoginScreen), findsOneWidget);
  });

  testWidgets('company dashboard shows metrics and switches the period', (
    tester,
  ) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyDashboardScreen()));

    expect(find.text('Licencias & Cobertura'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('84% adopción'), findsOneWidget);
    expect(find.text('Sesiones Mes'), findsOneWidget);
    expect(find.text('118'), findsOneWidget);
    expect(find.text('32 disponibles'), findsOneWidget);
    expect(find.text('Dra. Camila Rivas'), findsOneWidget);
    expect(find.text('Lic. Mateo Fernández'), findsOneWidget);
    expect(find.text('Dra. Elena Restrepo'), findsOneWidget);
    expect(find.text('\$3,000,000 COP'), findsOneWidget);

    // Al pasar a Trimestral las sesiones se multiplican por 3.
    final quarterly = find.byKey(const Key('periodQuarterly'));
    await tester.ensureVisible(quarterly);
    await tester.tap(quarterly);
    await tester.pumpAndSettle();

    expect(find.text('Sesiones Trim.'), findsOneWidget);
    expect(find.text('354'), findsOneWidget);
    expect(find.text('96 disponibles'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard actions explain what needs to be connected', (
    tester,
  ) async {
    await _setViewport(tester, width: 360, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyDashboardScreen()));
    final assign = find.byKey(const Key('assignLicensesButton'));

    await tester.ensureVisible(assign);
    await tester.tap(assign);
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _companyPermissionsTests() {
  testWidgets('dashboard link opens the permissions matrix and goes back', (
    tester,
  ) async {
    await _setViewport(tester, width: 430, height: 1400);
    await tester.pumpWidget(const MaterialApp(home: CompanyDashboardScreen()));
    final link = find.byKey(const Key('permissionMatrixLink'));

    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.byType(CompanyPermissionsScreen), findsOneWidget);
    expect(find.text('Matriz Dinámica de Permisos'), findsOneWidget);
    expect(find.text('Niveles de Segregación Operativa'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver al panel'));
    await tester.pumpAndSettle();
    expect(find.byType(CompanyDashboardScreen), findsOneWidget);
  });

  testWidgets('permissions matrix lists the four actors and their access', (
    tester,
  ) async {
    await _setViewport(tester, width: 390, height: 1400);
    await tester.pumpWidget(
      const MaterialApp(home: CompanyPermissionsScreen()),
    );

    expect(find.text('OPER 1'), findsOneWidget);
    expect(find.text('OPER 2'), findsOneWidget);
    expect(find.text('4 Roles Configurados'), findsOneWidget);
    expect(find.text('Empresa / RRHH'), findsOneWidget);
    expect(find.text('Dra. Camila Rivas'), findsOneWidget);
    expect(find.text('Karen Lucia Zapata Castaño'), findsOneWidget);
    expect(find.text('Oscar Flerez'), findsOneWidget);
    expect(find.text('Bloqueado por Secreto Médico'), findsOneWidget);
    expect(find.text('Inaccesible por Diseño'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('companion switches can be turned off and on', (tester) async {
    await _setViewport(tester, width: 390, height: 1400);
    await tester.pumpWidget(
      const MaterialApp(home: CompanyPermissionsScreen()),
    );
    final alerts = find.byKey(const Key('switch-alerts'));

    await tester.ensureVisible(alerts);
    expect(tester.widget<Switch>(alerts).value, isTrue);

    await tester.tap(alerts);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(alerts).value, isFalse);

    await tester.tap(alerts);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(alerts).value, isTrue);
  });

  testWidgets('saving the matrix explains what still needs connecting', (
    tester,
  ) async {
    await _setViewport(tester, width: 390, height: 1400);
    await tester.pumpWidget(
      const MaterialApp(home: CompanyPermissionsScreen()),
    );
    final save = find.byKey(const Key('saveMatrixButton'));

    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _setViewport(
  WidgetTester tester, {
  double width = 430,
  double height = 1200,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
