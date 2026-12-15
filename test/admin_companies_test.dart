import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/admin_companies_screen.dart';
import 'package:mindjora_clinica/repositories/admin_service.dart';

class _FakeAdminService extends AdminService {
  bool? aprobado;

  @override
  Future<List<SolicitudEmpresaPendiente>> empresasPendientes() async {
    return const [
      SolicitudEmpresaPendiente(
        id: 7,
        nombre: 'Empresa Nueva',
        codigo: 'EMP-NUEVA',
        nit: '900123456',
        cantidad: 3,
      ),
    ];
  }

  @override
  Future<void> aprobarEmpresa(
    int idEmpresa,
    bool aprobar, {
    String? motivo,
  }) async {
    aprobado = aprobar;
  }
}

void main() {
  testWidgets('lista y aprueba una empresa pendiente', (tester) async {
    final service = _FakeAdminService();
    await tester.pumpWidget(
      MaterialApp(home: AdminCompaniesScreen(service: service)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('adminCompany_7')), findsOneWidget);
    expect(find.text('Empresa Nueva'), findsOneWidget);

    await tester.tap(find.byKey(const Key('adminCompanyApprove_7')));
    await tester.pumpAndSettle();

    expect(service.aprobado, isTrue);
  });
}
