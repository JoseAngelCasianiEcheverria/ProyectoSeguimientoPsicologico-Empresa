import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/alerta.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/psychologist_notifications_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

void main() {
  setUp(() => PsicologoData.override = null);

  Future<void> abrir(WidgetTester tester, FakePsicologoData fuente) async {
    PsicologoData.override = fuente;
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: PsychologistNotificationsScreen()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('arma la lista con alertas, citas y seguimientos criticos',
      (tester) async {
    final fuente = FakePsicologoData(
      seguimiento: <SeguimientoDiario>[
        SeguimientoDiario(
          id: 1,
          idPaciente: 21,
          fecha: DateTime.now(),
          nivelAnimo: 12,
          esCritico: true,
        ),
      ],
    );

    await abrir(tester, fuente);

    expect(find.text('Centro de notificaciones'), findsOneWidget);
    expect(find.textContaining('Alerta'), findsWidgets);
    expect(find.textContaining('Cita ·'), findsWidgets);
    expect(find.textContaining('Seguimiento crítico'), findsOneWidget);
    // Contadores: 2 alertas abiertas, 3 citas activas y 1 critico.
    expect(find.text('2'), findsWidgets);
    expect(find.text('3'), findsWidgets);
    expect(find.text('1'), findsWidgets);
  });

  testWidgets('sin datos no inventa notificaciones', (tester) async {
    await abrir(
      tester,
      FakePsicologoData(
        alertas_: <Alerta>[],
        citas: <Cita>[],
        seguimiento: <SeguimientoDiario>[],
      ),
    );

    expect(find.text('Sin notificaciones'), findsOneWidget);
    expect(find.textContaining('Cita ·'), findsNothing);
    expect(find.textContaining('Seguimiento crítico'), findsNothing);
  });

  testWidgets('con error ofrece reintentar', (tester) async {
    await abrir(tester, FakePsicologoData(fallaAlCargar: true));

    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Sin notificaciones'), findsNothing);
  });
}
