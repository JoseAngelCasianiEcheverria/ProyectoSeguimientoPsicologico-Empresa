import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/perfil_psicologo.dart';
import 'package:mindjora_clinica/psychologist_profile_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

/// Pruebas de la pantalla de perfil del psicologo.
///
/// Lo que se verifica es el contrato de la pantalla: precarga lo que hay en la
/// base, guarda solo el nombre (lo unico que la cuenta puede escribir), muestra
/// las credenciales como datos de lectura y no cierra sesion sin preguntar.
void main() {
  late FakePsicologoData fake;

  setUp(() => fake = FakePsicologoData());
  tearDown(() => PsicologoData.override = null);

  Future<void> abrir(
    WidgetTester tester, {
    FakePsicologoData? fuente,
    CambiarClave? cambiarClave,
    ElegirFoto? elegirFoto,
    VoidCallback? onLogout,
  }) async {
    PsicologoData.override = fuente ?? fake;
    tester.view.physicalSize = const Size(430, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: PsychologistProfileScreen(
          onLogout: onLogout,
          cambiarClave: cambiarClave,
          elegirFoto: elegirFoto,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String textoDe(WidgetTester tester, Key clave) => tester
      .widget<TextField>(find.byKey(clave))
      .controller!
      .text;

  testWidgets('precarga el nombre y muestra la ficha como lectura', (
    tester,
  ) async {
    await abrir(tester);

    expect(fake.llamadas, contains('idPsicologo'));
    expect(fake.llamadas, contains('perfil(19)'));
    expect(textoDe(tester, const Key('campoPerfilNombre')), 'Yani Casiani');

    // Las credenciales se ven, pero no hay campos para editarlas.
    expect(find.text('Psicóloga clínica'), findsWidgets);
    expect(find.text('8421'), findsOneWidget);
    expect(find.text('+57 300 123 4567'), findsOneWidget);
    expect(find.text('TCC (Cognitivo-Conductual)'), findsOneWidget);
    expect(find.text('Alta validada'), findsOneWidget);
    expect(find.byKey(const Key('campoPerfilColegiatura')), findsNothing);
    expect(find.byKey(const Key('campoPerfilTelefono')), findsNothing);

    expect(find.text('yani.casiani@mindjora.demo'), findsOneWidget);
    // Sin cambios pendientes no hay barra de guardado.
    expect(find.byKey(const Key('guardarPerfil')), findsNothing);
  });

  testWidgets('guarda el nombre editado y avisa', (tester) async {
    await abrir(tester);

    await tester.enterText(
      find.byKey(const Key('campoPerfilNombre')),
      'Yani Casiani Echeverría',
    );
    await tester.pumpAndSettle();

    final guardar = find.byKey(const Key('guardarPerfil'));
    await tester.ensureVisible(guardar);
    await tester.tap(guardar);
    await tester.pumpAndSettle();

    expect(fake.llamadas, contains('actualizarNombre(19)'));
    expect(fake.nombreGuardado, 'Yani Casiani Echeverría');
    expect(find.text('Perfil actualizado.'), findsOneWidget);
    // Guardado: la barra desaparece.
    expect(find.byKey(const Key('guardarPerfil')), findsNothing);
  });

  testWidgets('sin nombre no llama a la base', (tester) async {
    await abrir(tester);

    await tester.enterText(find.byKey(const Key('campoPerfilNombre')), '');
    await tester.pumpAndSettle();

    final guardar = find.byKey(const Key('guardarPerfil'));
    await tester.ensureVisible(guardar);
    await tester.tap(guardar);
    await tester.pumpAndSettle();

    expect(find.text('Escribe tu nombre.'), findsOneWidget);
    expect(
      fake.llamadas.any((c) => c.startsWith('actualizarNombre')),
      isFalse,
    );
  });

  testWidgets('un nombre de una letra no se guarda', (tester) async {
    await abrir(tester);

    await tester.enterText(find.byKey(const Key('campoPerfilNombre')), 'Y');
    await tester.pumpAndSettle();

    final guardar = find.byKey(const Key('guardarPerfil'));
    await tester.ensureVisible(guardar);
    await tester.tap(guardar);
    await tester.pumpAndSettle();

    expect(find.text('Escribe el nombre completo.'), findsOneWidget);
    expect(
      fake.llamadas.any((c) => c.startsWith('actualizarNombre')),
      isFalse,
    );
  });

  testWidgets('si la base rechaza el guardado, el cambio no se pierde', (
    tester,
  ) async {
    final conError = FakePsicologoData(
      errorAlGuardar: 'No se pudo guardar tu nombre: la cuenta no tiene '
          'permiso sobre esa fila.',
    );
    await abrir(tester, fuente: conError);

    await tester.enterText(
      find.byKey(const Key('campoPerfilNombre')),
      'Yani C. Echeverría',
    );
    await tester.pumpAndSettle();

    final guardar = find.byKey(const Key('guardarPerfil'));
    await tester.ensureVisible(guardar);
    await tester.tap(guardar);
    await tester.pumpAndSettle();

    expect(
      find.text('No se pudo guardar tu nombre: la cuenta no tiene permiso '
          'sobre esa fila.'),
      findsOneWidget,
    );
    // Sigue sucio: la barra sigue ahi para reintentar.
    expect(find.byKey(const Key('guardarPerfil')), findsOneWidget);
    expect(
      textoDe(tester, const Key('campoPerfilNombre')),
      'Yani C. Echeverría',
    );
  });

  testWidgets('descartar devuelve el nombre a lo guardado', (tester) async {
    await abrir(tester);

    await tester.enterText(find.byKey(const Key('campoPerfilNombre')), 'Otro');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('descartarPerfil')));
    await tester.pumpAndSettle();

    expect(textoDe(tester, const Key('campoPerfilNombre')), 'Yani Casiani');
    expect(find.byKey(const Key('guardarPerfil')), findsNothing);
  });

  testWidgets('el boton de tarifas abre la pantalla de precios', (tester) async {
    await abrir(tester);

    final boton = find.byKey(const Key('abrirTarifasDesdePerfil'));
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Gestión de Práctica y Tarifas'), findsOneWidget);
  });

  testWidgets('sin solicitud de alta avisa que no hay ficha', (tester) async {
    await abrir(
      tester,
      fuente: FakePsicologoData(
        perfil: const PerfilPsicologo(
          id: 19,
          nombre: 'Yani Casiani',
          esIndependiente: true,
          email: 'yani.casiani@mindjora.demo',
        ),
      ),
    );

    expect(
      find.textContaining('Todavía no tienes ficha profesional'),
      findsOneWidget,
    );
    expect(find.text('Alta validada'), findsNothing);
  });

  testWidgets('la foto elegida se sube y queda como avatar', (tester) async {
    await abrir(
      tester,
      elegirFoto: (_) async => Uint8List.fromList(<int>[1, 2, 3]),
    );

    await tester.tap(find.byKey(const Key('cambiarFotoPerfil')));
    await tester.pumpAndSettle();

    expect(fake.llamadas, contains('actualizarAvatar(19)'));
    expect(fake.avatarSubido?.largo, 3);
    expect(fake.avatarSubido?.extension, 'png');
    expect(find.text('Foto actualizada.'), findsOneWidget);
    expect(find.byKey(const Key('fotoPerfil')), findsOneWidget);
  });

  testWidgets('cancelar el selector no sube nada', (tester) async {
    await abrir(tester, elegirFoto: (_) async => null);

    await tester.tap(find.byKey(const Key('cambiarFotoPerfil')));
    await tester.pumpAndSettle();

    expect(fake.llamadas.any((c) => c.startsWith('actualizarAvatar')), isFalse);
  });

  testWidgets('una foto de mas de 2 MB no se sube', (tester) async {
    await abrir(
      tester,
      elegirFoto: (_) async => Uint8List(2 * 1024 * 1024 + 1),
    );

    await tester.tap(find.byKey(const Key('cambiarFotoPerfil')));
    await tester.pumpAndSettle();

    expect(find.text('La foto pesa más de 2 MB. Elige una más liviana.'),
        findsOneWidget);
    expect(fake.llamadas.any((c) => c.startsWith('actualizarAvatar')), isFalse);
  });

  testWidgets('si la subida falla, avisa y conserva la pantalla', (
    tester,
  ) async {
    await abrir(
      tester,
      fuente: FakePsicologoData(
        errorAlGuardar: 'Falta preparar el almacenamiento de fotos '
            '(migracion 16).',
      ),
      elegirFoto: (_) async => Uint8List.fromList(<int>[1]),
    );

    await tester.tap(find.byKey(const Key('cambiarFotoPerfil')));
    await tester.pumpAndSettle();

    expect(
      find.text('Falta preparar el almacenamiento de fotos (migracion 16).'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('fotoPerfil')), findsNothing);
  });

  testWidgets('con foto guardada se dibuja la imagen', (tester) async {
    await abrir(
      tester,
      fuente: FakePsicologoData(
        perfil: const PerfilPsicologo(
          id: 19,
          nombre: 'Yani Casiani',
          esIndependiente: true,
          fotoUrl: 'https://cdn.test/avatares/yani.jpg',
        ),
      ),
    );

    expect(find.byKey(const Key('fotoPerfil')), findsOneWidget);
  });

  testWidgets('la contrasena nueva no puede ser igual a la actual', (
    tester,
  ) async {
    await abrir(tester, cambiarClave: (_, _) async => null);

    await tester.tap(find.byKey(const Key('cambiarClave')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('claveActual')), 'Segura-2026');
    await tester.enterText(find.byKey(const Key('claveNueva')), 'Segura-2026');
    await tester.enterText(find.byKey(const Key('claveRepetir')), 'Segura-2026');
    await tester.tap(find.byKey(const Key('confirmarClave')));
    await tester.pumpAndSettle();

    expect(
      find.text('La contraseña nueva tiene que ser distinta de la actual.'),
      findsOneWidget,
    );
  });

  testWidgets('si el servicio rechaza la clave, el dialogo sigue abierto', (
    tester,
  ) async {
    await abrir(
      tester,
      cambiarClave: (_, _) async => 'La contrasena actual no coincide.',
    );

    await tester.tap(find.byKey(const Key('cambiarClave')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('claveActual')), 'mala');
    await tester.enterText(find.byKey(const Key('claveNueva')), 'Nueva-2026');
    await tester.enterText(find.byKey(const Key('claveRepetir')), 'Nueva-2026');
    await tester.tap(find.byKey(const Key('confirmarClave')));
    await tester.pumpAndSettle();

    expect(find.text('La contrasena actual no coincide.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('con la clave cambiada avisa y cierra el dialogo', (
    tester,
  ) async {
    await abrir(tester, cambiarClave: (_, _) async => null);

    await tester.tap(find.byKey(const Key('cambiarClave')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('claveActual')), 'Vieja-2026');
    await tester.enterText(find.byKey(const Key('claveNueva')), 'Nueva-2026');
    await tester.enterText(find.byKey(const Key('claveRepetir')), 'Nueva-2026');
    await tester.tap(find.byKey(const Key('confirmarClave')));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Contraseña actualizada.'), findsOneWidget);
  });

  testWidgets('cerrar sesion pide confirmacion', (tester) async {
    var cerradas = 0;
    await abrir(tester, onLogout: () => cerradas++);

    final boton = find.byKey(const Key('cerrarSesionDesdePerfil'));
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar sesión?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Cerrar sesión').last);
    await tester.pumpAndSettle();
    expect(cerradas, 1);
  });

  testWidgets('si el perfil no carga, ofrece reintentar', (tester) async {
    await abrir(tester, fuente: FakePsicologoData(fallaAlCargar: true));

    expect(find.text('No se pudo abrir tu perfil'), findsOneWidget);
    expect(find.byKey(const Key('reintentarPerfil')), findsOneWidget);
  });
}
