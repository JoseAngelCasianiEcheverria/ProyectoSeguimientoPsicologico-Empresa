import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/mensaje_chat.dart';
import 'package:mindjora_clinica/psychologist_chat_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

void main() {
  late FakePsicologoData fake;

  setUp(() => fake = FakePsicologoData());
  tearDown(() => PsicologoData.override = null);

  Future<void> abrir(WidgetTester tester, FakePsicologoData fuente) async {
    PsicologoData.override = fuente;
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: PsychologistChatScreen(
          idPsicologo: 19,
          idPaciente: 22,
          nombrePaciente: 'Jaider Mercado',
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('carga el hilo y muestra los mensajes del paciente', (
    tester,
  ) async {
    fake.mensajesChatDe[22] = <MensajeChat>[
      MensajeChat(
        id: 1,
        autorId: 22,
        texto: 'Hola, no he podido dormir.',
        fecha: DateTime(2026, 11, 11, 9, 30),
      ),
    ];

    await abrir(tester, fake);

    expect(fake.llamadas, contains('mensajesChat(19, 22)'));
    expect(fake.llamadas, contains('escucharChat(19, 22)'));
    expect(find.text('Hola, no he podido dormir.'), findsOneWidget);
    expect(find.text('Conversación privada'), findsOneWidget);
  });

  testWidgets('enviar guarda el mensaje y lo pinta en el hilo', (tester) async {
    await abrir(tester, fake);

    await tester.enterText(find.byKey(const Key('chatInput')), '  ¿Cómo sigues?  ');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sendChatButton')));
    await tester.pumpAndSettle();

    expect(
      fake.llamadas.any((c) => c.startsWith('enviarMensajeChat(19, 22)')),
      isTrue,
    );
    expect(fake.mensajesChatDe[22]!.single.texto, '¿Cómo sigues?');
    expect(find.text('¿Cómo sigues?'), findsOneWidget);
  });

  testWidgets('un texto vacío no llama a la base', (tester) async {
    await abrir(tester, fake);

    await tester.enterText(find.byKey(const Key('chatInput')), '   ');
    await tester.pump();

    final boton = tester.widget<IconButton>(
      find.byKey(const Key('sendChatButton')),
    );
    expect(boton.onPressed, isNull);
    expect(
      fake.llamadas.any((c) => c.startsWith('enviarMensajeChat')),
      isFalse,
    );
  });

  testWidgets('si el envio falla avisa y conserva el texto', (tester) async {
    final roto = FakePsicologoData(errorAlGuardar: 'Sin conexión.');
    await abrir(tester, roto);

    await tester.enterText(find.byKey(const Key('chatInput')), 'Hola');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sendChatButton')));
    await tester.pumpAndSettle();

    expect(find.text('Sin conexión.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(const Key('chatInput'))).controller!.text,
      'Hola',
    );
  });

  testWidgets('sin mensajes invita a escribir el primero', (tester) async {
    await abrir(tester, fake);

    expect(find.text('Aún no hay mensajes'), findsOneWidget);
    expect(
      find.text('Escribe el primero para contactar a Jaider Mercado.'),
      findsOneWidget,
    );
  });
}
