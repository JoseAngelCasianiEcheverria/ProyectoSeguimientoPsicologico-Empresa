import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindjora_clinica/main.dart';
import 'package:mindjora_clinica/psychologist_alerts_screen.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/psychologist_practice_settings_screen.dart';
import 'package:mindjora_clinica/register_screen.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

void main() {
  // La pantalla del psicologo pide los datos a la capa de datos. Sin esto los
  // tests pegarian a Supabase de verdad y fallarian por red, no por lo que
  // verifican. Ademas, con el falso, se comprueba de verdad que la pantalla
  // arma la agenda a partir de datos externos y no de literales.
  late FakePsicologoData fake;

  // El login ya no es de mentira: consulta Supabase de verdad. Sin este doble,
  // los tests que entran por el formulario pegarian a la red.
  late AuthService authFalso;

  setUp(() {
    fake = FakePsicologoData();
    PsicologoData.override = fake;
    authFalso = _AuthQuePasa();
  });

  tearDown(() {
    // Sin limpiar, el global se filtra al test siguiente.
    PsicologoData.override = null;
  });

  testWidgets('renders the Mindjora clinical sign-in screen', (tester) async {
    await _setViewport(tester);
    await tester.pumpWidget(MindjoraApp(auth: authFalso));

    expect(find.text('MINDJORA'), findsOneWidget);
    expect(find.text('Acceso Especialista'), findsOneWidget);
    expect(find.text('Portal Clínico v1.4'), findsOneWidget);
    expect(find.text('Correo profesional'), findsOneWidget);
    expect(find.text('Verificación en dos pasos (2FA)'), findsOneWidget);
    expect(find.text('Acceder al Consultorio'), findsOneWidget);
  });

  testWidgets('con sesion guardada abre el panel sin pedir credenciales', (
    tester,
  ) async {
    await _setViewport(tester);
    await tester.pumpWidget(MindjoraApp(auth: authFalso, sesionActiva: true));
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('cerrar sesion desde la sesion restaurada vuelve al login', (
    tester,
  ) async {
    await _setViewport(tester);
    await tester.pumpWidget(MindjoraApp(auth: authFalso, sesionActiva: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Perfil profesional'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.logout_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('login header and two-factor panel fit a narrow mobile screen', (
    tester,
  ) async {
    await _setViewport(tester, width: 360, height: 800);
    await tester.pumpWidget(MindjoraApp(auth: authFalso));

    expect(find.text('Acceso Especialista'), findsOneWidget);
    expect(find.text('Verificación en dos pasos (2FA)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('valid credentials open the psychologist home screen', (
    tester,
  ) async {
    await _setViewport(tester);
    await tester.pumpWidget(MindjoraApp(auth: authFalso));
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
    expect(find.text('Yani Casiani'), findsOneWidget);
    expect(find.text('PRÓXIMA CONSULTA INMEDIATA'), findsOneWidget);
    await tester.tap(find.byKey(const Key('navAgenda')));
    await tester.pumpAndSettle();
    // Aparece en la agenda y en la alerta.
    expect(find.text('Karen Lucia Zapata Castaño'), findsWidgets);
    expect(find.text('Agenda de Hoy'), findsOneWidget);
    await tester.tap(find.byKey(const Key('navInicio')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Perfil profesional'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('shows and hides the password', (tester) async {
    await _setViewport(tester);
    await tester.pumpWidget(MindjoraApp(auth: authFalso));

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
    await tester.pumpWidget(MindjoraApp(auth: authFalso));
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

  testWidgets('psychologist home matches the clinical dashboard', (
    tester,
  ) async {
    await _setViewport(tester, width: 390, height: 844);
    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));
    await tester.pumpAndSettle();
    // La pantalla pide los datos al montar. Sin esperar, se afirma sobre el
    // estado de carga y el test pasa por el motivo equivocado.
    await tester.pumpAndSettle();

    expect(find.text('Yani Casiani'), findsOneWidget);
    expect(find.text('PRÓXIMA CONSULTA INMEDIATA'), findsOneWidget);
    // La sala virtual no se ofrece: no hay enlace de videollamada que abrir.
    expect(find.text('Ingresar a Sala Virtual'), findsNothing);
    expect(find.text('Alertas Clínicas Recientes'), findsOneWidget);
    // Aparece en la proxima consulta y en la alerta.
    expect(find.text('Jaider Mercado'), findsWidgets);
    expect(find.text('Aviso de Confidencialidad Sanitaria'), findsOneWidget);

    await tester.tap(find.byKey(const Key('navAgenda')));
    await tester.pumpAndSettle();
    expect(find.text('Agenda de Hoy'), findsOneWidget);
    // Aparece en la agenda.
    expect(find.text('Karen Lucia Zapata Castaño'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selecting another day updates the agenda cards', (tester) async {
    await _setViewport(tester, width: 430, height: 1000);
    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('navAgenda')));
    await tester.pumpAndSettle();
    expect(find.text('Agenda de Hoy'), findsOneWidget);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await tester.tap(find.byKey(Key('day-${tomorrow.day}')));
    await tester.pumpAndSettle();

    // Antes eran dos coincidencias: el titulo y una etiqueta fija que decia
    // 'Agenda del dia'. Esa etiqueta era texto inventado y ya no existe, asi
    // que queda solo el titulo, que si viene del dia seleccionado.
    expect(find.textContaining('Agenda del '), findsOneWidget);
    expect(find.text('Agenda de Hoy'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('practice settings open from the existing home screen', (
    tester,
  ) async {
    await _setViewport(tester, width: 390, height: 844);
    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Gestión de Turnos'));
    await tester.tap(find.text('Gestión de Turnos'));
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistPracticeSettingsScreen), findsOneWidget);
    expect(find.text('Gestión de Práctica y Tarifas'), findsOneWidget);
    expect(find.text('Modalidad de Atención'), findsOneWidget);
    expect(find.text('Tarifas y convenios'), findsOneWidget);
    expect(find.text('Horarios semanales'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Volver a la agenda'));
    await tester.pumpAndSettle();
    expect(find.byType(PsychologistPracticeSettingsScreen), findsNothing);
    expect(find.text('PRÓXIMA CONSULTA INMEDIATA'), findsOneWidget);
  });

  testWidgets('practice settings controls adapt on mobile', (tester) async {
    await _setViewport(tester, width: 360, height: 800);
    await tester.pumpWidget(
      const MaterialApp(home: PsychologistPracticeSettingsScreen()),
    );

    expect(find.text('Tarifa Particular Estándar'), findsOneWidget);
    expect(find.text('Evaluación Pre-sesión (GAD/PHQ)'), findsOneWidget);
    expect(find.byKey(const Key('schedule-S-D')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('15 min'));
    await tester.tap(find.text('15 min'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('alerts dashboard opens from the home screen', (tester) async {
    await _setViewport(tester, width: 390, height: 844);
    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('openAlertsDashboardButton')),
    );
    await tester.tap(find.byKey(const Key('openAlertsDashboardButton')));
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistAlertsScreen), findsOneWidget);
    expect(find.text('Alertas Tempranas y Evolución'), findsOneWidget);
    // El nombre del paciente sale de la alerta, no de un literal.
    expect(find.text('Jaider Mercado'), findsWidgets);
    expect(find.text('Karen Lucia Zapata Castaño'), findsWidgets);
    // El texto de la alerta es el que escribio el trigger en la base.
    expect(
      find.text('Tuvo 3 días seguidos con ánimo bajo. El último registro '
          'fue de 12 puntos sobre 100.'),
      findsOneWidget,
    );
    // El bloque que antes prometia un equipo de guardia ahora explica las
    // reglas reales del motor.
    expect(find.text('Cómo se generan estas alertas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('alerts dashboard tabs show follow-up and clinical metrics', (
    tester,
  ) async {
    await _setViewport(tester, width: 390, height: 844);
    await tester.pumpWidget(
      const MaterialApp(home: PsychologistAlertsScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('alertsTab-1')));
    await tester.pumpAndSettle();
    expect(find.text('Seguimiento de pacientes'), findsOneWidget);
    // La adherencia sale de los registros de la base, no de un texto fijo.
    expect(find.textContaining('sin registro'), findsWidgets);
    expect(find.textContaining('% adherencia'), findsWidgets);
    expect(find.text('Jaider Mercado'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('alertsTab-2')));
    await tester.pumpAndSettle();
    expect(find.text('Métricas clínicas'), findsOneWidget);
    expect(find.text('Pacientes en el panel'), findsOneWidget);
    expect(find.text('Registro diario de ánimo'), findsOneWidget);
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

/// Servicio de autenticacion que siempre deja entrar.
class _AuthQuePasa extends AuthService {
  @override
  Future<ResultadoLogin> iniciarSesion(String correo, String contrasena) async {
    return const ResultadoLogin.ok();
  }

  @override
  Future<String?> rolActual() async => 'PSICOLOGO';

  @override
  Future<void> cerrarSesion() async {
    // El cierre real consulta Supabase; en tests solo hace falta el efecto de
    // volver al login.
  }
}
