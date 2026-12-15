import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/admin_login_screen.dart';
import 'package:mindjora_clinica/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('el arranque abre el acceso de administrador', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MindjoraApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(AdminLoginScreen), findsOneWidget);
    expect(find.text('Administración'), findsOneWidget);
    expect(find.byKey(const Key('mindjoraLogo')), findsOneWidget);
    expect(find.text('¿Nueva entidad u organización?'), findsNothing);
  });
}
