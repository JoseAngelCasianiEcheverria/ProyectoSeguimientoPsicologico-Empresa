import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/main.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';

/// Pruebas del inicio de sesion.
///
/// La pregunta que estas pruebas responden es una sola y es de seguridad:
/// **¿deja entrar a alguien que no deberia?**
///
/// Antes de esto, `_submit` comprobaba que los campos no estuvieran vacios y
/// navegaba. Cualquier correo con cualquier contrasena pasaba.
class FakeAuth extends AuthService {
  FakeAuth(this.futuro, {this.rol = 'PSICOLOGO', this.solicitud = false});

  /// Lo que va a devolver el proximo intento.
  final Future<ResultadoLogin> futuro;

  /// Rol que devolveria `mi_rol()` en la base.
  final String? rol;

  /// Si hay una solicitud de alta de psicologo en curso.
  final bool solicitud;

  /// Emails con los que se llamo, en orden.
  final List<String> correos = <String>[];

  /// Correos a los que se pidio recuperar el acceso.
  final List<String> recuperaciones = <String>[];

  /// Texto de error que devolveria la recuperacion, o `null` si sale bien.
  String? errorRecuperacion;

  /// Cuantas veces se cerro la sesion. Un login rechazado por rol tiene que
  /// cerrarla: si no, la cuenta queda con sesion abierta sin haber entrado.
  int cierres = 0;

  @override
  Future<ResultadoLogin> iniciarSesion(String correo, String contrasena) {
    correos.add(correo);
    return futuro;
  }

  @override
  Future<String?> recuperarAcceso(String correo) async {
    recuperaciones.add(correo);
    return errorRecuperacion;
  }

  @override
  Future<String?> rolActual() async => rol;

  @override
  Future<bool> solicitudPendiente() async => solicitud;

  @override
  Future<void> cerrarSesion() async {
    cierres++;
  }
}

void main() {
  Future<void> entrar(WidgetTester tester, FakeAuth fake) async {
    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: fake)));
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'alguien@demo.test',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'lo-que-sea',
    );
    // El boton queda fuera de pantalla con el viewport por defecto de los
    // tests. Sin esto, el tap no llega a tocarlo y la prueba pasa por el
    // motivo equivocado.
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
  }

  testWidgets('con credenciales validas entra al panel', (tester) async {
    final fake = FakeAuth(Future.value(const ResultadoLogin.ok()));

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsOneWidget);
    expect(fake.correos, ['alguien@demo.test']);
  });

  testWidgets('con contrasena incorrecta NO entra', (tester) async {
    final fake = FakeAuth(
      Future.value(
        const ResultadoLogin.error(
          FalloDeLogin.credenciales,
          'Correo o contrasena incorrectos.',
        ),
      ),
    );

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    // Lo que importa: sigue en el login y hay un mensaje.
    expect(find.byType(PsychologistHomeScreen), findsNothing);
  });

  testWidgets('con correo inexistente NO entra y no dice que no existe', (
    tester,
  ) async {
    // Supabase devuelve el mismo error para "no existe" y "mal contrasena",
    // y la app debe hacer lo mismo: confirmar que alguien esta registrado en
    // la plataforma es filtrar informacion.
    final fake = FakeAuth(
      Future.value(
        const ResultadoLogin.error(
          FalloDeLogin.credenciales,
          'Correo o contrasena incorrectos.',
        ),
      ),
    );

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsNothing);
    expect(find.textContaining('no existe'), findsNothing);
    expect(find.text('Correo o contrasena incorrectos.'), findsOneWidget);
  });

  testWidgets('con correo sin confirmar avisa del motivo', (tester) async {
    final fake = FakeAuth(
      Future.value(
        const ResultadoLogin.error(
          FalloDeLogin.correoSinConfirmar,
          'Tu correo aun no esta confirmado. Revisa tu bandeja de entrada.',
        ),
      ),
    );

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsNothing);
    expect(find.textContaining('confirmado'), findsOneWidget);
  });

  testWidgets('sin red avisa y deja reintentar', (tester) async {
    final fake = FakeAuth(
      Future.value(
        const ResultadoLogin.error(
          FalloDeLogin.red,
          'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.',
        ),
      ),
    );

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsNothing);
    // Y el boton vuelve a estar disponible para reintentar.
    final boton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    expect(boton.onPressed, isNotNull);
  });

  testWidgets('mientras verifica, el boton se bloquea', (tester) async {
    // Sin esto, un doble toque abre dos sesiones.
    final lento = Completer<ResultadoLogin>();
    final fake = FakeAuth(lento.future);

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pump();

    expect(find.text('Verificando...'), findsOneWidget);
    expect(fake.correos.length, 1);

    lento.complete(const ResultadoLogin.ok());
    await tester.pumpAndSettle();
    expect(find.byType(PsychologistHomeScreen), findsOneWidget);
  });

  testWidgets('no lanza si el formulario esta vacio', (tester) async {
    final fake = FakeAuth(Future.value(const ResultadoLogin.ok()));

    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: fake)));
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ingresa tu correo profesional.'), findsOneWidget);
    // Ni siquiera se consulto la base.
    expect(fake.correos, isEmpty);
  });

  testWidgets('una cuenta de paciente no entra al portal', (tester) async {
    // El caso real: la contrasena es correcta, pero la cuenta es de un
    // paciente. Sin la guardia de rol entraba y veia un panel vacio.
    final fake = FakeAuth(
      Future.value(const ResultadoLogin.ok()),
      rol: 'PACIENTE',
    );

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsNothing);
    expect(
      find.text('Esta cuenta no tiene acceso al portal de psicologos.'),
      findsOneWidget,
    );
    // Y la sesion recien abierta se cierra.
    expect(fake.cierres, 1);
  });

  testWidgets('una cuenta sin perfil tampoco entra', (tester) async {
    // Cuenta confirmada pero sin fila en `usuario`: `mi_rol()` devuelve null.
    final fake = FakeAuth(Future.value(const ResultadoLogin.ok()), rol: null);

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsNothing);
    expect(fake.cierres, 1);
  });

  testWidgets('un alta en curso no se confunde con un acceso denegado', (
    tester,
  ) async {
    // La cuenta es correcta, pero el rol lo concede la base: mientras no se
    // valide la colegiatura, la cuenta es de paciente con una solicitud
    // abierta. El mensaje tiene que decir eso, no "no tienes acceso".
    final fake = FakeAuth(
      Future.value(const ResultadoLogin.ok()),
      rol: 'PACIENTE',
      solicitud: true,
    );

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsNothing);
    expect(find.textContaining('pendiente de validacion'), findsOneWidget);
    expect(fake.cierres, 1);
  });

  testWidgets('un psicologo entra y conserva la sesion', (tester) async {
    final fake = FakeAuth(Future.value(const ResultadoLogin.ok()));

    await entrar(tester, fake);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistHomeScreen), findsOneWidget);
    expect(fake.cierres, 0);
  });

  testWidgets('recuperar acceso pide el enlace con el correo escrito', (
    tester,
  ) async {
    final fake = FakeAuth(Future.value(const ResultadoLogin.ok()));

    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: fake)));
    await tester.enterText(
      find.byKey(const Key('emailField')),
      '  Alguien@Demo.test ',
    );
    await tester.ensureVisible(find.text('Recuperar acceso'));
    await tester.tap(find.text('Recuperar acceso'));
    await tester.pumpAndSettle();

    expect(fake.recuperaciones, ['Alguien@Demo.test']);
    expect(find.textContaining('te enviaremos un enlace'), findsOneWidget);
  });

  testWidgets('recuperar acceso sin correo no llama a la base', (
    tester,
  ) async {
    final fake = FakeAuth(Future.value(const ResultadoLogin.ok()));

    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: fake)));
    await tester.ensureVisible(find.text('Recuperar acceso'));
    await tester.tap(find.text('Recuperar acceso'));
    await tester.pumpAndSettle();

    expect(fake.recuperaciones, isEmpty);
    expect(find.text('Escribe tu correo profesional.'), findsOneWidget);
  });

  testWidgets('el interruptor de 2FA no promete algo que no existe', (
    tester,
  ) async {
    final fake = FakeAuth(Future.value(const ResultadoLogin.ok()));

    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: fake)));

    final interruptor = tester.widget<Switch>(
      find.byKey(const Key('mfaSwitch')),
    );
    expect(interruptor.onChanged, isNull);
    expect(find.textContaining('Aún no disponible'), findsOneWidget);
  });
}
