import 'package:flutter/material.dart';

import 'design_system.dart';
import 'paciente_login.dart';

void main() => runApp(const MindjoraPacienteApp());

// flutter run -t lib/main_paciente.dart --dart-define-from-file=.env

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
