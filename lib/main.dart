import 'package:flutter/material.dart';

import 'admin_login_screen.dart';
import 'admin_requests_screen.dart';
import 'repositories/admin_service.dart';
import 'theme/tokens.dart';

void main() => runApp(const MindjoraApp());

/// Arranque del portal de administración.
class MindjoraApp extends StatefulWidget {
  const MindjoraApp({super.key});

  @override
  State<MindjoraApp> createState() => _MindjoraAppState();
}

class _MindjoraAppState extends State<MindjoraApp> {
  final AdminService _service = AdminService();
  bool _verificando = true;
  bool _enPanel = false;

  @override
  void initState() {
    super.initState();
    _restaurarSesion();
  }

  Future<void> _restaurarSesion() async {
    final activa = await _service.sesionRestaurable();
    if (!mounted) return;
    setState(() {
      _enPanel = activa;
      _verificando = false;
    });
  }

  Future<void> _cerrarSesion() async {
    await _service.cerrarSesion();
    if (!mounted) return;
    setState(() => _enPanel = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mindjora | Administración',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: AppTypography.interfaceFamily,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.brand,
          surface: AppColors.background,
        ),
      ),
      home: _verificando
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _enPanel
          ? AdminRequestsScreen(service: _service, onLogout: _cerrarSesion)
          : AdminLoginScreen(
              service: _service,
              onAuthenticated: () {
                if (mounted) setState(() => _enPanel = true);
              },
            ),
    );
  }
}
