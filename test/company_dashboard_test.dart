import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/company_dashboard_screen.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

class _FakeCompanyService extends CompanyService {
  String? ultimoEstado;

  @override
  Future<EmpresaResumen?> miEmpresa() async {
    return const EmpresaResumen(
      id: 1,
      nombre: 'Empresa Prueba',
      codigo: 'EMP-PRUEBA',
      cantidad: 20,
    );
  }

  @override
  Future<List<TrabajadorEmpresa>> trabajadores() async {
    return const [
      TrabajadorEmpresa(
        id: 1,
        nombre: 'Ana Perez',
        email: 'ana@ejemplo.com',
        puesto: 'PSICOLOGO',
        salario: 1250000,
      ),
    ];
  }

  @override
  Future<String?> correoAdmin() async => 'admin@ejemplo.com';

  @override
  Future<List<PsicologoParaNomina>> psicologosParaNomina() async {
    return const [
      PsicologoParaNomina(
        idUsuario: 2,
        nombre: 'Luis Gomez',
        email: 'luis@ejemplo.com',
        titulo: 'Psicólogo clínico',
      ),
    ];
  }

  @override
  Future<void> cambiarEstadoTrabajador(int idTrabajador, String estado) async {
    ultimoEstado = estado;
  }

  @override
  Future<List<({int idPsicologo, String nombre, int total})>>
      pacientesAtendidos({DateTime? desde, DateTime? hasta}) async {
    return const [(idPsicologo: 2, nombre: 'Luis Gomez', total: 3)];
  }

  @override
  Future<void> guardarHorarios(
    int idPsicologo,
    List<({DateTime inicio, DateTime fin})> slots,
  ) async {}
}

void main() {
  testWidgets('el panel muestra la empresa y la nomina reales', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CompanyDashboardScreen(service: _FakeCompanyService())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Empresa Prueba'), findsOneWidget);
    expect(find.text('EMP-PRUEBA'), findsOneWidget);
    expect(find.text('\$1,250,000 COP'), findsOneWidget);
    expect(find.byKey(const Key('deleteWorker_1')), findsOneWidget);
    expect(find.text('Facturación Corporativa'), findsNothing);
    expect(find.text('Licencias & Cobertura'), findsNothing);
  });

  testWidgets('abre el perfil con el codigo y el numero de empleados',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CompanyDashboardScreen(service: _FakeCompanyService())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('companyProfileButton')));
    await tester.pumpAndSettle();

    expect(find.text('Perfil de la empresa'), findsOneWidget);
    expect(find.byKey(const Key('companyProfileCode')), findsOneWidget);
    expect(find.text('EMP-PRUEBA'), findsWidgets);
    expect(find.text('1 empleados'), findsOneWidget);
    expect(find.text('admin@ejemplo.com'), findsOneWidget);
  });

  testWidgets('agregar a nomina lista psicologos y solo pide salario',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CompanyDashboardScreen(service: _FakeCompanyService())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('companyAgregarNominaButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nominaCandidate_2')), findsOneWidget);
    expect(find.text('Luis Gomez'), findsOneWidget);
    expect(find.byKey(const Key('newWorkerSalaryField')), findsOneWidget);
    expect(find.byKey(const Key('newWorkerNameField')), findsNothing);
  });

  testWidgets('inactiva un trabajador desde la nomina', (tester) async {
    final service = _FakeCompanyService();
    await tester.pumpWidget(
      MaterialApp(home: CompanyDashboardScreen(service: service)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('workerState_1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('toggleWorker_1')));
    await tester.pumpAndSettle();

    expect(service.ultimoEstado, 'INACTIVO');
    expect(find.text('INACTIVO'), findsWidgets);
  });

  testWidgets('abre rendimiento y horarios con la metrica real', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CompanyDashboardScreen(service: _FakeCompanyService())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('companyMetricsButton')));
    await tester.pumpAndSettle();

    expect(find.text('Rendimiento y horarios'), findsOneWidget);
    expect(find.byKey(const Key('companyMetricTotal_2')), findsOneWidget);
    expect(find.byKey(const Key('companyScheduleSaveButton')), findsOneWidget);
  });
}
