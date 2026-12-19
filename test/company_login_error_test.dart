import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/company_login_screen.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

class _FakeCompanyService extends CompanyService {
  @override
  Future<ResultadoLoginEmpresa> iniciarSesion(
    String correo,
    String contrasena,
  ) async {
    return const ResultadoLoginEmpresa.exito();
  }

  @override
  Future<void> guardarPreferenciaSesion(bool mantener) async {}

  @override
  Future<({String estado, String? motivo})?> estadoEmpresa() async {
    throw Exception('fallo la RPC de estado');
  }
}

void main() {
  testWidgets(
    'si estadoEmpresa falla, avisa y se queda en el login sin navegar',
    (tester) async {
      final service = _FakeCompanyService();
      await tester.pumpWidget(
        MaterialApp(
          home: CompanyLoginScreen(
            service: service,
            onAuthenticated: () async => await service.estadoEmpresa(),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('companyEmailField')),
        'admin@ejemplo.com',
      );
      await tester.enterText(
        find.byKey(const Key('companyPasswordField')),
        'contrasena123',
      );
      await tester.ensureVisible(find.byKey(const Key('companyLoginButton')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('companyLoginButton')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text(
          'No pudimos verificar el estado de la empresa. Intenta de nuevo.',
        ),
        findsOneWidget,
      );
      expect(find.byType(CompanyLoginScreen), findsOneWidget);
      expect(find.text('Entrar al panel de gestión'), findsOneWidget);
    },
  );
}
