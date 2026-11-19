import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/alerta.dart';
import 'package:mindjora_clinica/psychologist_alerts_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

/// Pruebas de la pantalla de Alertas.
///
/// Lo que se verifica es que la pantalla **usa los datos que le llegan** y
/// que sus acciones llegan a la base. Antes esta pantalla tenia todo escrito
/// a mano, asi que estas pruebas no existian.
void main() {
  late FakePsicologoData fake;

  setUp(() => fake = FakePsicologoData());
  tearDown(() => PsicologoData.override = null);

  Future<void> abrir(WidgetTester tester, FakePsicologoData fuente) async {
    PsicologoData.override = fuente;
    tester.view.physicalSize = const Size(430, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PsychologistAlertsScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('consulta la capa de datos y no usa literales', (tester) async {
    await abrir(tester, fake);

    expect(fake.llamadas, contains('idPsicologo'));
    expect(fake.llamadas.any((c) => c.startsWith('alertas(')), isTrue);
    expect(fake.llamadas.any((c) => c.startsWith('agenda(')), isTrue);
    expect(fake.llamadas.any((c) => c.startsWith('seguimientoDePacientes(')), isTrue);
    expect(fake.llamadas.any((c) => c.startsWith('tareas(')), isTrue);
  });

  testWidgets('muestra la alerta con el nombre y el motivo de la base', (
    tester,
  ) async {
    await abrir(tester, fake);

    // El nombre y el texto vienen de la fila de `alerta`.
    expect(find.text('Jaider Mercado'), findsWidgets);
    expect(
      find.text('Tuvo 3 días seguidos con ánimo bajo. El último registro '
          'fue de 12 puntos sobre 100.'),
      findsOneWidget,
    );
    // La tarjeta lleva la severidad real, no la del diseño.
    expect(find.text('ALERTA ROJA • PRIORIDAD INMEDIATA'), findsOneWidget);
    expect(find.text('ALERTA ÁMBAR • PRIORIDAD MODERADA'), findsOneWidget);
  });

  testWidgets('el badge cuenta las alertas abiertas', (tester) async {
    await abrir(tester, fake);

    // El falso tiene dos alertas abiertas: una ALTA y una MEDIA.
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('marcar atendida cierra la alerta y avisa', (tester) async {
    await abrir(tester, fake);

    final boton = find.text('Marcar atendida').first;
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(
      fake.llamadas.any((c) => c.startsWith('cambiarEstadoAlerta(2, ATENDIDA)')),
      isTrue,
    );
    expect(find.text('Alerta marcada como atendida.'), findsOneWidget);
    // La de Jaider salio de la lista: solo queda la de Karen.
    expect(find.textContaining('días seguidos con ánimo bajo'), findsNothing);
  });

  testWidgets('atender alerta abre el chat y la deja atendida', (tester) async {
    await abrir(tester, fake);

    final boton = find.text('Atender alerta').first;
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(
      fake.llamadas.any((c) => c.startsWith('cambiarEstadoAlerta(2, ATENDIDA)')),
      isTrue,
    );
    expect(fake.llamadas, contains('mensajesChat(19, 21)'));
    expect(find.text('Conversación privada'), findsOneWidget);
  });

  testWidgets('descartar cambia el estado de la alerta', (tester) async {
    await abrir(tester, fake);

    final boton = find.text('Descartar').first;
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(
      fake.llamadas.any((c) => c.startsWith('cambiarEstadoAlerta(2, DESCARTADA)')),
      isTrue,
    );
    expect(find.text('Alerta descartada.'), findsOneWidget);
  });

  testWidgets('sin alertas abiertas lo dice, en vez de mostrar una lista vacia', (
    tester,
  ) async {
    final sinAlertas = FakePsicologoData(alertas_: const <Alerta>[]);
    await abrir(tester, sinAlertas);

    expect(find.textContaining('No hay alertas por ahora'), findsOneWidget);
    expect(find.text('Marcar atendida'), findsNothing);
  });

  testWidgets('si la carga falla lo dice y ofrece reintentar', (tester) async {
    final roto = FakePsicologoData(fallaAlCargar: true);
    await abrir(tester, roto);

    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Marcar atendida'), findsNothing);
  });

  testWidgets('el tab de seguimiento muestra la adherencia calculada', (
    tester,
  ) async {
    await abrir(tester, fake);

    await tester.tap(find.byKey(const Key('alertsTab-1')));
    await tester.pumpAndSettle();

    expect(find.text('Seguimiento de pacientes'), findsOneWidget);
    // Oscar registro los 7 dias: adherencia completa.
    expect(find.text('100% adherencia'), findsWidgets);
    // El badge viene de la base, no de un texto fijo.
    expect(find.textContaining('sin registro'), findsWidgets);
  });

  testWidgets('el tab de metricas usa los datos del panel', (tester) async {
    await abrir(tester, fake);

    await tester.tap(find.byKey(const Key('alertsTab-2')));
    await tester.pumpAndSettle();

    expect(find.text('Métricas clínicas'), findsOneWidget);
    expect(find.text('Pacientes en el panel'), findsOneWidget);
    // El falso tiene 3 pacientes en el panel.
    expect(find.text('3'), findsWidgets);
    expect(find.text('Alertas abiertas'), findsOneWidget);
  });
}
