import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/main_paciente.dart';

void main() {
  testWidgets('el portal del paciente arranca en su propio login',
      (tester) async {
    await tester.pumpWidget(const MindjoraPacienteApp());
    await tester.pump();

    // Si el entry point apuntara al login del psicologo, este texto no
    // existiria y la prueba fallaria.
    expect(find.text('PORTAL PACIENTE'), findsOneWidget);
    expect(find.text('Regístrate como Paciente'), findsOneWidget);
  });
}
