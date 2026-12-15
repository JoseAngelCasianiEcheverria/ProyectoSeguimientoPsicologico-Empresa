import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/company_pending_screen.dart';

void main() {
  testWidgets('muestra el estado pendiente', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CompanyPendingScreen()),
    );

    expect(find.byKey(const Key('companyPendingTitle')), findsOneWidget);
    expect(find.text('Registro pendiente'), findsOneWidget);
    expect(find.byKey(const Key('companyPendingReason')), findsNothing);
  });

  testWidgets('muestra el motivo cuando fue rechazada', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CompanyPendingScreen(motivo: 'Datos incompletos'),
      ),
    );

    expect(find.text('Empresa rechazada'), findsOneWidget);
    expect(find.byKey(const Key('companyPendingReason')), findsOneWidget);
    expect(find.textContaining('Datos incompletos'), findsOneWidget);
  });
}
