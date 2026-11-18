import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/analisis_ia.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/psychologist_clinical_record_screen.dart';
import 'package:mindjora_clinica/psychologist_tests_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';
import 'package:mindjora_clinica/tests/instrumentos_test.dart';

import 'support/fake_psicologo_data.dart';

void main() {
  group('instrumentos', () {
    test('los cinco instrumentos tienen sus items', () {
      expect(instrumentos.map((i) => i.codigo), <String>[
        'PHQ-9',
        'GAD-7',
        'PSS-14',
        'ASRS-18',
        'AQ-10',
      ]);
      expect(phq9.total, 9);
      expect(gad7.total, 7);
      expect(pss14.total, 14);
      expect(asrs18.total, 18);
      expect(aq10.total, 10);
      for (final instrumento in instrumentos) {
        expect(instrumento.opciones, isNotEmpty);
        expect(
          instrumento.items.every((item) => item.texto.trim().isNotEmpty),
          isTrue,
        );
      }
    });

    test('sin respuestas el puntaje es cero y el maximo suma cada item', () {
      for (final instrumento in instrumentos) {
        expect(instrumento.puntajeTotal(const <int?>[]), 0);
        final esperado = instrumento.items.fold<int>(
          0,
          (suma, item) => suma +
              (item.opcionesConPunto != null
                  ? 1
                  : instrumento.opciones.length - 1),
        );
        expect(instrumento.maximo, esperado);
      }
      expect(phq9.maximo, 27);
      expect(gad7.maximo, 21);
      expect(aq10.maximo, 10);
    });

    test('el PSS-14 puntua al reves los items en positivo', () {
      final invertidos =
          pss14.items.where((item) => item.invertido).length;
      expect(invertidos, 7);
      final primeraInvertida =
          pss14.items.indexWhere((item) => item.invertido);
      expect(pss14.puntajeTotal(<int?>[]..length = pss14.total), 0);
      final respuestas = List<int?>.filled(pss14.total, null);
      respuestas[primeraInvertida] = pss14.opciones.length - 1;
      expect(pss14.puntajeTotal(respuestas), 0);
      respuestas[primeraInvertida] = 0;
      expect(pss14.puntajeTotal(respuestas), pss14.opciones.length - 1);
    });

    test('el AQ-10 suma un punto solo en las opciones marcadas', () {
      final respuestas = List<int?>.filled(aq10.total, null);
      final conPunto = aq10.items.first.opcionesConPunto!;
      respuestas[0] = conPunto.first;
      expect(aq10.puntajeTotal(respuestas), 1);
      respuestas[0] = List<int>.generate(aq10.opciones.length, (i) => i)
          .firstWhere((i) => !conPunto.contains(i));
      expect(aq10.puntajeTotal(respuestas), 0);
    });

    test('solo GAD-7 y AQ-10 traen banda de interpretacion', () {
      expect(gad7.interpretar(0), 'Ansiedad mínima');
      expect(gad7.interpretar(4), 'Ansiedad mínima');
      expect(gad7.interpretar(5), 'Ansiedad leve');
      expect(gad7.interpretar(10), 'Ansiedad moderada');
      expect(gad7.interpretar(15), 'Ansiedad moderada a grave');
      expect(aq10.interpretar(6), 'Sin indicio de remisión');
      expect(aq10.interpretar(7), contains('remitir'));
      expect(phq9.interpretar(10), isNull);
      expect(pss14.interpretar(20), isNull);
      expect(asrs18.interpretar(20), isNull);
      expect(phq9.requiereRevisionHumana, isTrue);
    });

    test('instrumentoPorCodigo encuentra por codigo y no inventa', () {
      expect(instrumentoPorCodigo('PSS-14'), same(pss14));
      expect(instrumentoPorCodigo('NO-EXISTE'), isNull);
      expect(instrumentoPorCodigo(null), isNull);
    });
  });

  group('pantalla de tests', () {
    late FakePsicologoData fake;

    setUp(() => fake = FakePsicologoData());
    tearDown(() => PsicologoData.override = null);

    Future<void> abrir(WidgetTester tester, Widget pantalla) async {
      PsicologoData.override = fake;
      tester.view.physicalSize = const Size(600, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: pantalla));
      await tester.pumpAndSettle();
    }

    testWidgets('el catalogo lista los cinco instrumentos', (tester) async {
      await abrir(tester, const PsychologistTestsScreen());
      for (final instrumento in instrumentos) {
        expect(find.text(instrumento.nombre), findsOneWidget);
      }
    });

    testWidgets('el catalogo asigna el instrumento al paciente como tarea',
        (tester) async {
      await abrir(tester, const PsychologistTestsScreen());
      await tester.tap(find.text('GAD-7'));
      await tester.pumpAndSettle();

      expect(find.text('Asignar como tarea'), findsOneWidget);
      await tester.tap(
        find.byWidgetPredicate((widget) => widget is DropdownButtonFormField),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oscar Flerez').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Asignar como tarea'));
      await tester.pumpAndSettle();

      final asignada = fake.tareaAsignada;
      expect(asignada, isNotNull);
      expect(asignada!.idPsicologo, FakePsicologoData.idPsicologoDemo);
      expect(asignada.idPaciente, 22);
      expect(asignada.instrumento, 'GAD-7');
    });

    testWidgets('la ficha clinica muestra la sugerencia guardada',
        (tester) async {
      fake.analisisGuardados = const <AnalisisIa>[
        AnalisisIa(
          instrumento: 'GAD-7',
          puntaje: 12,
          resumen: 'Resumen guardado de la cita.',
          sugerencias: <String>['Trabajar respiración diafragmática.'],
          prioridad: 'media',
        ),
      ];
      await abrir(
        tester,
        PsychologistClinicalRecordScreen(
          cita: Cita(
            id: 55,
            idPaciente: 20,
            idPsicologo: FakePsicologoData.idPsicologoDemo,
            fechaHora: DateTime.now(),
            estado: EstadoCita.completada,
            modalidad: TipoModalidad.presencial,
            nombrePaciente: 'Karen Zapata',
          ),
        ),
      );

      expect(find.text('Apoyo con IA'), findsOneWidget);
      expect(find.text('Resumen guardado de la cita.'), findsOneWidget);
      expect(find.text('Trabajar respiración diafragmática.'), findsOneWidget);
      expect(find.text('Asignar test'), findsOneWidget);
    });
  });
}
