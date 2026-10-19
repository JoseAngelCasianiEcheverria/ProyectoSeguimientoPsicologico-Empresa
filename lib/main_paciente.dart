import 'package:flutter/material.dart';

import 'design_system.dart';
import 'paciente_login.dart';

void main() => runApp(const MindjoraPacienteApp());

/// Punto de entrada del portal del paciente.
///
/// Es una app distinta a la del psicologo (`lib/main.dart`), pero comparte el
/// mismo repositorio, la misma base de datos y el mismo contrato de diseno.
/// Se compila con:
///
///   flutter run -t lib/main_paciente.dart --dart-define-from-file=.env
class MindjoraPacienteApp extends StatelessWidget {
  const MindjoraPacienteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MINDJORA · Pacientes',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const PacienteLoginPage(),
    );
  }
}
