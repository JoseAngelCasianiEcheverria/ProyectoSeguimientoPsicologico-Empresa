import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindjora_clinica/main.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/register_screen.dart';

void main() {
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
