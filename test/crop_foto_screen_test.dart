import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/crop_foto_screen.dart';

/// PNG de 1x1 transparente, el valido mas pequeno. Basta para montar la
/// pantalla: lo que se prueba es el flujo, no la calidad de la imagen.
final Uint8List _png = Uint8List.fromList(<int>[
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1,
  0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84,
  120, 218, 99, 100, 96, 248, 95, 15, 0, 2, 135, 1, 128, 235, 71, 186, 146,
  0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

void main() {
  // Abre el recorte desde un boton y guarda lo que devuelve la ruta, que es
  // justo lo que la pantalla del perfil recibe.
  Future<ValueNotifier<Uint8List?>> abrir(WidgetTester tester) async {
    final resultado = ValueNotifier<Uint8List?>(null);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            key: const Key('abrir'),
            onPressed: () async {
              resultado.value = await Navigator.of(context).push<Uint8List>(
                MaterialPageRoute<Uint8List>(
                  builder: (_) => CropFotoScreen(bytes: _png),
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('abrir')));
    await tester.pumpAndSettle();
    return resultado;
  }

  testWidgets('muestra la imagen, la instruccion y los controles', (
    tester,
  ) async {
    await abrir(tester);

    expect(find.text('Arrastra la imagen para ajustarla'), findsOneWidget);
    expect(find.byKey(const Key('imagenPorRecortar')), findsOneWidget);
    expect(find.byKey(const Key('acercarRecorte')), findsOneWidget);
    expect(find.byKey(const Key('alejarRecorte')), findsOneWidget);
    expect(find.byKey(const Key('subirRecorte')), findsOneWidget);
  });

  testWidgets('cerrar no devuelve nada', (tester) async {
    final resultado = await abrir(tester);

    await tester.tap(find.byKey(const Key('cerrarRecorte')));
    await tester.pumpAndSettle();

    expect(find.byType(CropFotoScreen), findsNothing);
    expect(resultado.value, isNull);
  });

  testWidgets('el zoom responde sin salirse del limite', (tester) async {
    await abrir(tester);

    // Cinco pulsaciones hacia adentro: el tope es 3x, asi que no debe lanzar.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const Key('acercarRecorte')));
      await tester.pump();
    }
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.byKey(const Key('alejarRecorte')));
      await tester.pump();
    }

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('subirRecorte')), findsOneWidget);
  });

  // El camino de "subir" no se prueba aqui: la captura usa `toImage`, que en
  // flutter_test espera al motor real y deja el spinner girando. Se verifica a
  // mano en el navegador.
}
