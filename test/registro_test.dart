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
  _AuthFalsa(this.resultado, {this.codigoValido});

  final ResultadoRegistro resultado;
  final String? codigoValido;
  _Envio? ultimo;
  int cierres = 0;
  int validaciones = 0;

  @override
  Future<ResultadoCodigoEmpresa> verificarCodigoEmpresa(String codigo) async {
    validaciones++;
    final texto = codigo.trim().toUpperCase();
    if (codigoValido != null && texto != codigoValido) {
      return ResultadoCodigoEmpresa.error(
        'No encontramos una empresa con el código $texto.',
      );
    }
    return ResultadoCodigoEmpresa.valido(
      texto,
      'Consultorio Demo Mindjora',
    );
  }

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
    expect(fake.validaciones, 1);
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

  testWidgets('no registra si el codigo de empresa no existe en la base', (
    tester,
  ) async {
    final fake = _AuthFalsa(
      const ResultadoRegistro.exito(requiereConfirmacion: false),
      codigoValido: 'OTRA-EMPRESA',
    );
    await abrir(tester, fake);
    await llenar(tester);
    await enviar(tester);

    expect(
      find.text('No encontramos una empresa con el código DEMO-MINDJORA.'),
      findsOneWidget,
    );
    expect(fake.ultimo, isNull);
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
