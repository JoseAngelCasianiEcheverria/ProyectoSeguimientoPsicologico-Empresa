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

  /// Texto con exactamente [cantidad] palabras.
  String palabras(int cantidad) => List<String>.filled(cantidad, 'palabra').join(' ');

  setUp(() => fake = FakePsicologoData());
  tearDown(() => PsicologoData.override = null);

  Future<void> abrir(WidgetTester tester, FakePsicologoData fuente) async {
    PsicologoData.override = fuente;
    tester.view.physicalSize = const Size(600, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: PsychologistClinicalRecordScreen(cita: cita)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> llenarSoap(
    WidgetTester tester, {
    String? s,
    String? o,
    String? a,
    String? p,
  }) async {
    await tester.enterText(find.byKey(const Key('seccion_S')), s ?? palabras(30));
    await tester.enterText(find.byKey(const Key('seccion_O')), o ?? palabras(30));
    await tester.enterText(find.byKey(const Key('seccion_A')), a ?? palabras(30));
    await tester.enterText(find.byKey(const Key('seccion_P')), p ?? palabras(30));
    await tester.pumpAndSettle();
  }

  Future<void> guardar(WidgetTester tester) async {
    final boton = find.widgetWithText(FilledButton, 'Guardar ficha');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  testWidgets('carga la ficha SOAP guardada de la cita', (tester) async {
    fake.fichas[cita.id] = FichaClinica(
      idCita: 55,
      formato: FormatoNota.soap,
      secciones: <String, String>{
        'S': 'Subjetivo ${palabras(30)}',
        'O': 'Objetivo ${palabras(30)}',
        'A': 'Analisis ${palabras(30)}',
        'P': 'Plan ${palabras(30)}',
      },
    );

    await abrir(tester, fake);

    expect(fake.llamadas, contains('fichaDeCita(55)'));
    expect(find.textContaining('Subjetivo palabra'), findsOneWidget);
    expect(find.textContaining('Objetivo palabra'), findsOneWidget);
    expect(find.textContaining('Analisis palabra'), findsOneWidget);
    expect(find.textContaining('Plan palabra'), findsOneWidget);
    expect(find.text('Notas SOAP'), findsOneWidget);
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

  testWidgets('con menos de 30 palabras no guarda y avisa', (tester) async {
    await abrir(tester, fake);

    await llenarSoap(
      tester,
      s: palabras(29),
      o: palabras(10),
      a: palabras(30),
      p: palabras(30),
    );
    await guardar(tester);

    expect(fake.llamadas.any((c) => c.startsWith('guardarFicha')), isFalse);
    expect(
      find.text(
        'Completa las cuatro secciones con al menos 30 palabras cada una.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Escribe al menos 30 palabras.'),
      findsNWidgets(2),
    );
    expect(find.text('29/30 palabras'), findsOneWidget);
  });

  testWidgets('guardar escribe el formato y las cuatro secciones', (
    tester,
  ) async {
    await abrir(tester, fake);

    await llenarSoap(tester);
    await guardar(tester);

    expect(fake.llamadas, contains('guardarFicha(55)'));
    final guardada = fake.fichas[55];
    expect(guardada, isNotNull);
    expect(guardada!.formato, FormatoNota.soap);
    expect(
      guardada.secciones.keys,
      containsAll(<String>['S', 'O', 'A', 'P']),
    );
    expect(
      guardada.secciones['S']!.split(' ').length,
      FichaClinica.minimoPalabrasPorSeccion,
    );
    expect(find.text('Ficha clinica guardada.'), findsOneWidget);
  });

  testWidgets('el boton cambia a BIRP y guarda sus cuatro secciones', (
    tester,
  ) async {
    await abrir(tester, fake);

    await tester.tap(find.byKey(const Key('formatoToggle')));
    await tester.pumpAndSettle();

    expect(find.text('Notas BIRP'), findsOneWidget);
    for (final clave in <String>['B', 'I', 'R', 'P']) {
      expect(find.byKey(Key('seccion_$clave')), findsOneWidget);
    }

    await tester.enterText(find.byKey(const Key('seccion_B')), palabras(30));
    await tester.enterText(find.byKey(const Key('seccion_I')), palabras(30));
    await tester.enterText(find.byKey(const Key('seccion_R')), palabras(30));
    await tester.enterText(find.byKey(const Key('seccion_P')), palabras(30));
    await tester.pumpAndSettle();
    await guardar(tester);

    final guardada = fake.fichas[55];
    expect(guardada, isNotNull);
    expect(guardada!.formato, FormatoNota.birp);
    expect(
      guardada.secciones.keys,
      containsAll(<String>['B', 'I', 'R', 'P']),
    );
  });

  testWidgets('descartar vuelve a lo guardado', (tester) async {
    fake.fichas[cita.id] = const FichaClinica(
      idCita: 55,
      secciones: <String, String>{'S': 'Texto original.'},
    );
    await abrir(tester, fake);

    await tester.enterText(find.byKey(const Key('seccion_S')), 'Texto nuevo.');
    await tester.pumpAndSettle();
    final boton = find.widgetWithText(OutlinedButton, 'Descartar');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Texto original.'), findsOneWidget);
    expect(find.text('Texto nuevo.'), findsNothing);
  });

  testWidgets('si el guardado falla, muestra el error y no guarda',
      (tester) async {
    await abrir(tester, FakePsicologoData(errorAlGuardar: 'Sin permiso.'));

    await llenarSoap(tester);
    await guardar(tester);

    expect(find.text('Sin permiso.'), findsOneWidget);
  });
}
