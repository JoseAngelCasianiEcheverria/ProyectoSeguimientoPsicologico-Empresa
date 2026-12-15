import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/admin_requests_screen.dart';
import 'package:mindjora_clinica/repositories/admin_service.dart';

class _AdminServiceFalso extends AdminService {
  int? idAprobado;

  @override
  Future<List<SolicitudPsicologoPendiente>> solicitudesPendientes() async =>
      const [
        SolicitudPsicologoPendiente(
          idUsuario: 45,
          nombre: 'Ana Psicóloga',
          titulo: 'Psicología clínica',
          colegiatura: 'TP-123',
        ),
      ];

  @override
  Future<void> aprobarSolicitud(int idUsuario) async {
    idAprobado = idUsuario;
  }
}

void main() {
  testWidgets('muestra la solicitud y aprueba usando el id_usuario', (
    tester,
  ) async {
    final service = _AdminServiceFalso();
    await tester.pumpWidget(
      MaterialApp(
        home: AdminRequestsScreen(service: service, onLogout: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mindjoraHeaderLogo')), findsOneWidget);
    expect(find.text('ID de usuario: 45'), findsOneWidget);
    expect(find.text('Número de colegiatura: TP-123'), findsOneWidget);

    await tester.tap(find.byKey(const Key('adminApprove_45')));
    await tester.pumpAndSettle();

    expect(service.idAprobado, 45);
    expect(find.text('No hay solicitudes pendientes.'), findsOneWidget);
  });
}
