import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/register_screen.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';

/// Lo que el formulario le mando al servicio.
class _Envio {
  _Envio({
    required this.nombre,
    required this.correo,
    required this.codigoEmpresa,
    required this.enfoques,
  });

  final String nombre;
  final String correo;
  final String? codigoEmpresa;
  final List<String> enfoques;
}

class _AuthFalsa extends AuthService {
  _AuthFalsa(this.resultado);

  final ResultadoRegistro resultado;
  _Envio? ultimo;
  int cierres = 0;

  @override
  Future<ResultadoRegistro> registrarPsicologo({
    required String nombre,
    required String correo,
    required String contrasena,
    required String titulo,
    required String colegiatura,
    required String telefono,
    String? codigoEmpresa,
    List<String> enfoques = const <String>[],
  }) async {
    ultimo = _Envio(
      nombre: nombre,
      correo: correo,
      codigoEmpresa: codigoEmpresa,
      enfoques: enfoques,
    );
    return resultado;
  }

  @override
  Future<void> cerrarSesion() async {
    cierres++;
  }
}

void main() {
  Future<void> abrir(WidgetTester tester, _AuthFalsa fake) async {
    // El formulario es largo: con el viewport por defecto el boton de envio
    // queda fuera del arbol visible.
    tester.view.physicalSize = const Size(430, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: RegisterScreen(auth: fake)));
  }

  Future<void> llenar(
    WidgetTester tester, {
    String confirmacion = 'ClaveSegura2026',
  }) async {
    await tester.enterText(find.byKey(const Key('campoNombre')), 'Ana Perez');
    await tester.enterText(find.byKey(const Key('campoTitulo')), 'Psicologa');
    await tester.enterText(find.byKey(const Key('campoColegiatura')), 'CPsP-1');
    await tester.enterText(
      find.byKey(const Key('campoCorreo')),
      'ana@demo.test',
    );
    await tester.enterText(
      find.byKey(const Key('campoTelefono')),
      '+57 300 000 0000',
    );
    await tester.enterText(
      find.byKey(const Key('registerPasswordField')),
      'ClaveSegura2026',
    );
    await tester.enterText(
      find.byKey(const Key('registerConfirmField')),
      confirmacion,
    );
    await tester.enterText(
      find.byKey(const Key('organizationCodeField')),
      'DEMO-MINDJORA',
    );
    await tester.pump();
  }

  Future<void> enviar(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('registerSubmitButton')));
    await tester.tap(find.byKey(const Key('registerSubmitButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('las contrasenas distintas no llegan al servicio', (
    tester,
  ) async {
    final fake = _AuthFalsa(
      const ResultadoRegistro.exito(requiereConfirmacion: true),
    );
    await abrir(tester, fake);
    await llenar(tester, confirmacion: 'OtraClave2026');
    await enviar(tester);

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(fake.ultimo, isNull);
  });

  testWidgets('envia los datos y avisa que hay que confirmar el correo', (
    tester,
  ) async {
    final fake = _AuthFalsa(
      const ResultadoRegistro.exito(requiereConfirmacion: true),
    );
    await abrir(tester, fake);
    await llenar(tester);
    await enviar(tester);

    expect(fake.ultimo, isNotNull);
    expect(fake.ultimo!.nombre, 'Ana Perez');
    expect(fake.ultimo!.correo, 'ana@demo.test');
    expect(fake.ultimo!.codigoEmpresa, 'DEMO-MINDJORA');
    expect(fake.ultimo!.enfoques, isNotEmpty);
    expect(
      find.text(
        'Cuenta creada. Revisa tu correo para confirmarla. Después, un '
        'administrador validará tu colegiatura.',
      ),
      findsOneWidget,
    );
    // No se cierra una sesion que nunca se abrio.
    expect(fake.cierres, 0);
  });

  testWidgets('muestra el error del servicio y deja reintentar', (
    tester,
  ) async {
    final fake = _AuthFalsa(
      const ResultadoRegistro.error('Ya existe una cuenta con ese correo.'),
    );
    await abrir(tester, fake);
    await llenar(tester);
    await enviar(tester);

    expect(find.text('Ya existe una cuenta con ese correo.'), findsOneWidget);
    final boton = tester.widget<FilledButton>(
      find.byKey(const Key('registerSubmitButton')),
    );
    expect(boton.onPressed, isNotNull);
  });

  testWidgets('el ojito muestra y oculta cada contraseña', (tester) async {
    await abrir(
      tester,
      _AuthFalsa(const ResultadoRegistro.exito(requiereConfirmacion: false)),
    );

    EditableText campo(String clave) => tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(Key(clave)),
            matching: find.byType(EditableText),
          ),
        );

    expect(campo('registerPasswordField').obscureText, isTrue);
    expect(campo('registerConfirmField').obscureText, isTrue);

    await tester.tap(find.byKey(const Key('registerPasswordToggle')));
    await tester.pump();

    expect(campo('registerPasswordField').obscureText, isFalse);
    expect(campo('registerConfirmField').obscureText, isTrue);

    await tester.tap(find.byKey(const Key('registerConfirmToggle')));
    await tester.pump();

    expect(campo('registerConfirmField').obscureText, isFalse);
  });
}
