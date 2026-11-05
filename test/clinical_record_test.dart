import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/models/ficha_clinica.dart';
import 'package:mindjora_clinica/psychologist_clinical_record_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

void main() {
  late FakePsicologoData fake;
  final cita = Cita(
    id: 55,
    idPaciente: 20,
    idPsicologo: 19,
    fechaHora: DateTime.now(),
    estado: EstadoCita.completada,
    modalidad: TipoModalidad.presencial,
    motivoConsulta: 'Seguimiento',
    nombrePaciente: 'Karen Zapata',
  );

  setUp(() => fake = FakePsicologoData());
  tearDown(() => PsicologoData.override = null);

  Future<void> abrir(WidgetTester tester, FakePsicologoData fuente) async {
    PsicologoData.override = fuente;
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: PsychologistClinicalRecordScreen(cita: cita)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('carga la ficha guardada de la cita', (tester) async {
    fake.fichas[cita.id] = const FichaClinica(
      idCita: 55,
      notas: 'Se trabajo la respiracion.',
      diagnosticoDefinitivo: 'Trastorno de ansiedad.',
      planTerapeutico: 'Una tarea semanal.',
    );

    await abrir(tester, fake);

    expect(fake.llamadas, contains('fichaDeCita(55)'));
    expect(find.text('Se trabajo la respiracion.'), findsOneWidget);
    expect(find.text('Trastorno de ansiedad.'), findsOneWidget);
    expect(find.text('Una tarea semanal.'), findsOneWidget);
    expect(find.text('Ficha guardada previamente.'), findsOneWidget);
  });

  testWidgets('sin ficha lo dice y los botones empiezan deshabilitados',
      (tester) async {
    await abrir(tester, fake);

    expect(find.text('Sin ficha previa para esta cita.'), findsOneWidget);
    final guardar = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Guardar ficha'),
    );
    expect(guardar.onPressed, isNull);
  });

  testWidgets('guardar escribe la ficha en la capa de datos', (tester) async {
    await abrir(tester, fake);

    await tester.enterText(
      find.byKey(const Key('notasField')),
      'Notas de la sesion.',
    );
    await tester.enterText(
      find.byKey(const Key('diagnosticoField')),
      'Diagnostico definitivo.',
    );
    await tester.enterText(
      find.byKey(const Key('planField')),
      'Plan terapeutico.',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Guardar ficha'));
    await tester.pumpAndSettle();

    expect(fake.llamadas, contains('guardarFicha(55)'));
    final guardada = fake.fichas[55];
    expect(guardada, isNotNull);
    expect(guardada!.notas, 'Notas de la sesion.');
    expect(guardada.diagnosticoDefinitivo, 'Diagnostico definitivo.');
    expect(guardada.planTerapeutico, 'Plan terapeutico.');
    expect(find.text('Ficha clinica guardada.'), findsOneWidget);
  });

  testWidgets('descartar vuelve a lo guardado', (tester) async {
    fake.fichas[cita.id] = const FichaClinica(
      idCita: 55,
      notas: 'Texto original.',
    );
    await abrir(tester, fake);

    await tester.enterText(find.byKey(const Key('notasField')), 'Texto nuevo.');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Descartar'));
    await tester.pumpAndSettle();

    expect(find.text('Texto original.'), findsOneWidget);
    expect(find.text('Texto nuevo.'), findsNothing);
  });

  testWidgets('si el guardado falla, muestra el error y no guarda',
      (tester) async {
    await abrir(tester, FakePsicologoData(errorAlGuardar: 'Sin permiso.'));

    await tester.enterText(find.byKey(const Key('notasField')), 'Algo.');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar ficha'));
    await tester.pumpAndSettle();

    expect(find.text('Sin permiso.'), findsOneWidget);
  });
}
