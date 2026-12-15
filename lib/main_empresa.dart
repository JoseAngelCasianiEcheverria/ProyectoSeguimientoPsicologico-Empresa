import 'package:flutter/material.dart';

import 'company_dashboard_screen.dart';
import 'company_login_screen.dart';
import 'company_pending_screen.dart';
import 'repositories/company_service.dart';

void main() => runApp(const MindjoraEmpresaApp());

/// Entry point del portal de empresa desplegado en empresa.mindjora.me.
class MindjoraEmpresaApp extends StatefulWidget {
  const MindjoraEmpresaApp({super.key});

  @override
  State<MindjoraEmpresaApp> createState() => _MindjoraEmpresaAppState();
}

class _MindjoraEmpresaAppState extends State<MindjoraEmpresaApp> {
  final CompanyService _service = CompanyService();
  bool _verificando = true;
  bool _enPanel = false;
  ({String estado, String? motivo})? _estado;

  @override
  void initState() {
    super.initState();
    _restaurarSesion();
  }

  Future<void> _restaurarSesion() async {
    final activa = await _service.sesionRestaurable();
    ({String estado, String? motivo})? estado;
    if (activa) {
      try {
        estado = await _service.estadoEmpresa();
      } catch (_) {
        estado = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _estado = estado;
      _enPanel = activa && estado != null;
      _verificando = false;
    });
  }

  Future<void> _alAutenticar() async {
    final estado = await _service.estadoEmpresa();
    if (!mounted) return;
    setState(() {
      _estado = estado;
      _enPanel = estado != null;
    });
  }

  Future<void> _cerrarSesion() async {
    await _service.cerrarSesion();
    if (!mounted) return;
    setState(() {
      _estado = null;
      _enPanel = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mindjora | Empresa',
      debugShowCheckedModeBanner: false,
      home: _verificando
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : !_enPanel || _estado == null
          ? CompanyLoginScreen(
              service: _service,
              onAuthenticated: _alAutenticar,
            )
          : _estado!.estado == 'APROBADA'
          ? CompanyDashboardScreen(
              service: _service,
              onLogout: _cerrarSesion,
            )
          : CompanyPendingScreen(
              motivo: _estado!.estado == 'RECHAZADA' ? _estado!.motivo : null,
              onLogout: _cerrarSesion,
            ),
    );
  }
}
