import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/psychologist_practice_settings_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

void main() {
  const dias = <String, bool>{
    'LUN': true,
    'MAR': true,
    'MIÉ': true,
    'JUE': true,
    'VIE': true,
  };

  test('genera bloques de una hora para un dia activo', () {
    final slots = generarSlots(
      desde: DateTime.utc(2026, 10, 19, 5),
      diasActivos: dias,
      horarios: const [('LUN', '14:00 - 19:00 hrs', '')],
      dias: 7,
    );

    expect(slots, hasLength(5));
    expect(slots.first.inicio, DateTime.utc(2026, 10, 19, 19));
    expect(slots.first.fin, DateTime.utc(2026, 10, 19, 20));
    expect(slots.last.inicio, DateTime.utc(2026, 10, 19, 23));
  });

  test('parte el turno partido en dos tandas', () {
    final slots = generarSlots(
      desde: DateTime.utc(2026, 10, 20, 5),
      diasActivos: dias,
      horarios: const [('MAR', '09:00-13:00 / 16:00-20:00', '')],
      dias: 7,
    );

    expect(slots, hasLength(8));
    expect(slots.first.inicio, DateTime.utc(2026, 10, 20, 14));
    expect(slots.last.inicio, DateTime.utc(2026, 10, 21, 0));
  });

  test('no genera nada si el dia esta apagado', () {
    final slots = generarSlots(
      desde: DateTime.utc(2026, 10, 19, 5),
      diasActivos: {...dias, 'LUN': false},
      horarios: const [('LUN', '14:00 - 19:00 hrs', '')],
      dias: 7,
    );

    expect(slots, isEmpty);
  });

  test('descarta las franjas que ya pasaron', () {
    final slots = generarSlots(
      desde: DateTime.utc(2026, 10, 19, 21, 30),
      diasActivos: dias,
      horarios: const [('LUN', '14:00 - 19:00 hrs', '')],
      dias: 7,
    );

    expect(slots, hasLength(2));
    expect(slots.first.inicio, DateTime.utc(2026, 10, 19, 22));
  });

  test('S-D no genera franjas porque la pantalla no tiene horario propio', () {
    final slots = generarSlots(
      desde: DateTime.utc(2026, 10, 19, 5),
      diasActivos: const {'S-D': true},
      horarios: const [('S-D', '09:00 - 12:00 hrs', '')],
      dias: 7,
    );

    expect(slots, isEmpty);
  });

  group('pantalla de practica', () {
    late FakePsicologoData fake;

    setUp(() {
      fake = FakePsicologoData();
      PsicologoData.override = fake;
    });

    tearDown(() => PsicologoData.override = null);

    Future<void> abrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: PsychologistPracticeSettingsScreen()),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('guardar envia las franjas del dia que trae la base', (
      tester,
    ) async {
      final hoy = DateTime.now().toUtc().subtract(const Duration(hours: 5));
      final diasHastaLunes = hoy.weekday == 1 ? 7 : 8 - hoy.weekday;
      final lunes = DateTime.utc(hoy.year, hoy.month, hoy.day)
          .add(Duration(days: diasHastaLunes));
      fake.disponibilidad = [
        (
          inicio: lunes.add(const Duration(hours: 19)),
          fin: lunes.add(const Duration(hours: 20)),
        ),
      ];

      await abrir(tester);
      await tester.ensureVisible(
        find.byKey(const Key('savePracticeSettingsButton')),
      );
      await tester.tap(find.byKey(const Key('savePracticeSettingsButton')));
      await tester.pumpAndSettle();

      expect(fake.llamadas, contains('disponibilidadFutura(19)'));
      expect(fake.disponibilidad, isNotEmpty);
    });

    testWidgets('editar la tarifa guarda el monto en COP', (tester) async {
      await abrir(tester);
      await tester.ensureVisible(
        find.byKey(const Key('editStandardRateButton')),
      );
      await tester.tap(find.byKey(const Key('editStandardRateButton')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('standardRateField')),
        '200.000',
      );
      await tester.tap(find.byKey(const Key('saveStandardRateButton')));
      await tester.pumpAndSettle();

      expect(fake.tarifaGuardada, 200000);
      expect(find.text('\$ 40 USD / 200.000 COP'), findsOneWidget);
    });
  });
}
