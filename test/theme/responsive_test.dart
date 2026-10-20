/// Regresión de layout en anchos de escritorio.
///
/// Antes de este archivo, todas las pruebas de pantalla usaban viewports de
/// 390 o 430 px. El navegador de escritorio mide 1280 o más, y ahí el home
/// reventaba con `BoxConstraints forces an infinite width`.
///
/// La causa era `Size.fromHeight` como `minimumSize` en el tema: eso es
/// `Size(double.infinity, 48)`. En móvil el `ConstrainedBox` lo recortaba; en
/// escritorio no, y la pantalla quedaba en blanco.
///
/// Si alguien vuelve a poner un tamaño infinito en el tema, esto falla.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/main.dart';
import 'package:mindjora_clinica/psychologist_alerts_screen.dart';
import 'package:mindjora_clinica/psychologist_practice_settings_screen.dart';
import 'package:mindjora_clinica/register_screen.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';
import 'package:mindjora_clinica/theme/app_theme.dart';

import '../support/fake_psicologo_data.dart';

const anchos = <String, List<double>>{
  'movil 390x844': <double>[390, 844],
  'movil ancho 430x932': <double>[430, 932],
  'tablet 768x1024': <double>[768, 1024],
  'escritorio 1280x900': <double>[1280, 900],
  'escritorio 1920x1080': <double>[1920, 1080],
};

Future<void> _viewport(WidgetTester tester, double w, double h) async {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// El tema no puede exigir medidas infinitas. Esta es la asercion que
/// atrapaba el bug en la primera linea del stack.
void _sinAnchosInfinitos(WidgetTester tester) {
  final context = tester.element(find.byType(Scaffold).first);
  final theme = Theme.of(context);
  final estilos = <ButtonStyle?>[
    theme.filledButtonTheme.style,
    theme.outlinedButtonTheme.style,
    theme.textButtonTheme.style,
  ];

  for (final estilo in estilos) {
    final min = estilo?.minimumSize?.resolve(<WidgetState>{});
    if (min == null) continue;
    expect(
      min.width.isFinite,
      isTrue,
      reason: 'minimumSize con ancho infinito ($min) hace reventar el layout',
    );
    expect(
      min.height.isFinite,
      isTrue,
      reason: 'minimumSize con alto infinito ($min) hace reventar el layout',
    );
  }
}

void main() {
  // Igual que en widget_test.dart: la pantalla pide datos al montarse y sin
  // esto estos tests pegarian a Supabase de verdad, con lo que fallarian por
  // red y no por el desbordamiento que quieren verificar.
  setUp(() => PsicologoData.override = FakePsicologoData());
  // El login ahora autentica de verdad, asi que sin este doble estos tests
  // pegarian a Supabase y fallarian por red en vez de por el desbordamiento
  // que quieren medir.
  late AuthService authFalso;
  setUp(() {
    authFalso = _AuthQuePasa();
  });
  tearDown(() => PsicologoData.override = null);

  for (final entrada in anchos.entries) {
    final tam = entrada.value;

    testWidgets('ingresar y ver el home sin errores en ${entrada.key}', (
      WidgetTester tester,
    ) async {
      await _viewport(tester, tam[0], tam[1]);
      await tester.pumpWidget(MindjoraApp(auth: authFalso));

      final boton = find.widgetWithText(FilledButton, 'Acceder al Consultorio');
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pump();

      await tester.enterText(
        find.byKey(const Key('emailField')),
        'clinica@test.com',
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'segura123',
      );
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('PRÓXIMA CONSULTA INMEDIATA'), findsOneWidget);
    });

    testWidgets('el home no exige ancho infinito en ${entrada.key}', (
      WidgetTester tester,
    ) async {
      await _viewport(tester, tam[0], tam[1]);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const _HomeEnvuelto()),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      _sinAnchosInfinitos(tester);
    });

    testWidgets('tablero de alertas sin errores en ${entrada.key}', (
      WidgetTester tester,
    ) async {
      await _viewport(tester, tam[0], tam[1]);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const PsychologistAlertsScreen(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('ajustes de practica sin errores en ${entrada.key}', (
      WidgetTester tester,
    ) async {
      await _viewport(tester, tam[0], tam[1]);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const PsychologistPracticeSettingsScreen(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('registro de psicologo sin errores en ${entrada.key}', (
      WidgetTester tester,
    ) async {
      await _viewport(tester, tam[0], tam[1]);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const RegisterScreen()),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}

class _HomeEnvuelto extends StatelessWidget {
  const _HomeEnvuelto();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: null,
          child: Text('boton de prueba'),
        ),
      ),
    );
  }
}

/// Servicio de autenticacion que siempre deja entrar.
///
/// Existe porque el login paso a consultar Supabase de verdad, y estos tests
/// miden desbordamientos de layout, no autenticacion.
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
