import 'package:flutter/material.dart';

import 'admin_login_screen.dart';
import 'admin_requests_screen.dart';
import 'company_dashboard_screen.dart';
import 'company_login_screen.dart';
import 'company_pending_screen.dart';
import 'repositories/admin_service.dart';
import 'repositories/company_service.dart';

void main() => runApp(const MindjoraEmpresaApp());

/// Entry point del portal empresa y del acceso administrativo.
class MindjoraEmpresaApp extends StatefulWidget {
  const MindjoraEmpresaApp({super.key});

  @override
  State<MindjoraEmpresaApp> createState() => _MindjoraEmpresaAppState();
}

class _MindjoraEmpresaAppState extends State<MindjoraEmpresaApp> {
  final CompanyService _companyService = CompanyService();
  final AdminService _adminService = AdminService();
  bool _verificando = true;
  bool _enPanel = false;
  bool _esAdmin = false;
  bool _mostrarLoginAdmin = false;
  ({String estado, String? motivo})? _estadoEmpresa;

  @override
  void initState() {
    super.initState();
    _restaurarSesion();
  }

  Future<void> _restaurarSesion() async {
    final esAdmin = await _adminService.sesionEsAdministrador();
    if (esAdmin) {
      if (!mounted) return;
      setState(() {
        _esAdmin = true;
        _enPanel = true;
        _verificando = false;
      });
      return;
    }

    final activa = await _companyService.sesionRestaurable();
    ({String estado, String? motivo})? estado;
    if (activa) {
      try {
        estado = await _companyService.estadoEmpresa();
      } catch (_) {
        estado = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _estadoEmpresa = estado;
      _enPanel = activa && estado != null;
      _esAdmin = false;
      _verificando = false;
    });
  }

  Future<void> _alAutenticarEmpresa() async {
    final estado = await _companyService.estadoEmpresa();
    if (!mounted) return;
    setState(() {
      _estadoEmpresa = estado;
      _esAdmin = false;
      _enPanel = estado != null;
    });
  }

  void _alAutenticarAdmin() {
    if (!mounted) return;
    setState(() {
      _esAdmin = true;
      _enPanel = true;
      _mostrarLoginAdmin = false;
    });
  }

  Future<void> _cerrarSesion() async {
    await _adminService.cerrarSesion();
    if (!mounted) return;
    setState(() {
      _estadoEmpresa = null;
      _enPanel = false;
      _esAdmin = false;
      _mostrarLoginAdmin = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mindjora | Empresa',
      debugShowCheckedModeBanner: false,
      home: _verificando
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _enPanel && _esAdmin
          ? AdminRequestsScreen(
              service: _adminService,
              onLogout: _cerrarSesion,
            )
          : _enPanel && _estadoEmpresa != null
          ? _estadoEmpresa!.estado == 'APROBADA'
                ? CompanyDashboardScreen(
                    service: _companyService,
                    onLogout: _cerrarSesion,
                  )
                : CompanyPendingScreen(
                    motivo: _estadoEmpresa!.estado == 'RECHAZADA'
                        ? _estadoEmpresa!.motivo
                        : null,
                    onLogout: _cerrarSesion,
                  )
          : _mostrarLoginAdmin
          ? AdminLoginScreen(
              service: _adminService,
              onAuthenticated: _alAutenticarAdmin,
              onBack: () => setState(() => _mostrarLoginAdmin = false),
            )
          : CompanyLoginScreen(
              service: _companyService,
              onAuthenticated: _alAutenticarEmpresa,
              onAdminLogin: () => setState(() => _mostrarLoginAdmin = true),
            ),
    );
  }
}
