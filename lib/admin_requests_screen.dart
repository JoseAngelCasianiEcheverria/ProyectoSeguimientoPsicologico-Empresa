import 'package:flutter/material.dart';

import 'admin_companies_screen.dart';
import 'design_system.dart' show AppRadius;
import 'repositories/admin_service.dart';
import 'theme/tokens.dart';

class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen({
    super.key,
    required this.service,
    required this.onLogout,
  });

  final AdminService service;
  final VoidCallback onLogout;

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  List<SolicitudPsicologoPendiente> _solicitudes = const [];
  final Set<int> _aprobando = <int>{};
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final solicitudes = await widget.service.solicitudesPendientes();
      if (!mounted) return;
      setState(() {
        _solicitudes = solicitudes;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No pudimos cargar las solicitudes pendientes.';
        _cargando = false;
      });
    }
  }

  Future<void> _aprobar(SolicitudPsicologoPendiente solicitud) async {
    if (_aprobando.contains(solicitud.idUsuario)) return;
    setState(() => _aprobando.add(solicitud.idUsuario));
    try {
      await widget.service.aprobarSolicitud(solicitud.idUsuario);
      if (!mounted) return;
      setState(() {
        _solicitudes = _solicitudes
            .where((fila) => fila.idUsuario != solicitud.idUsuario)
            .toList();
      });
      _avisar('Solicitud de ${solicitud.nombre} aprobada.');
    } catch (error) {
      _avisar('No se pudo aprobar la solicitud: $error');
    } finally {
      if (mounted) setState(() => _aprobando.remove(solicitud.idUsuario));
    }
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/logo_mindjora_marca.jpg',
                key: const Key('mindjoraHeaderLogo'),
                width: 40,
                height: 40,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mindjora',
                  style: AppTypography.h3.copyWith(color: AppColors.brandDark),
                ),
                Text(
                  'ADMINISTRACIÓN',
                  style: AppTypography.micro.copyWith(
                    color: AppColors.brand,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('adminCompaniesButton'),
            tooltip: 'Empresas pendientes',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AdminCompaniesScreen(service: widget.service),
              ),
            ),
            color: AppColors.brand,
            icon: const Icon(Icons.apartment_outlined),
          ),
          IconButton(
            key: const Key('adminLogoutButton'),
            tooltip: 'Cerrar sesión',
            onPressed: widget.onLogout,
            color: AppColors.brand,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Solicitudes de psicólogos',
                    style: AppTypography.h1,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Revisa la información profesional. Al aceptar, se '
                    'asignará el rol de psicólogo.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_cargando)
                    const Center(child: CircularProgressIndicator())
                  else if (_error != null)
                    _panel(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(_error!),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _cargar,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (_solicitudes.isEmpty)
                    _panel(
                      child: const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No hay solicitudes pendientes.'),
                      ),
                    )
                  else
                    for (final solicitud in _solicitudes) _tarjeta(solicitud),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tarjeta(SolicitudPsicologoPendiente solicitud) {
    final ocupado = _aprobando.contains(solicitud.idUsuario);
    return _panel(
      key: Key('adminRequest_${solicitud.idUsuario}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology_outlined, color: AppColors.brand),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(solicitud.nombre, style: AppTypography.h3),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundSoft2,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'PENDIENTE',
                    style: AppTypography.micro.copyWith(
                      color: AppColors.brandDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _dato(
              Icons.badge_outlined,
              'ID de usuario: ${solicitud.idUsuario}',
            ),
            if (solicitud.titulo != null)
              _dato(Icons.school_outlined, solicitud.titulo!),
            if (solicitud.colegiatura != null)
              _dato(
                Icons.verified_outlined,
                'Número de colegiatura: ${solicitud.colegiatura}',
              ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: Key('adminApprove_${solicitud.idUsuario}'),
                onPressed: ocupado ? null : () => _aprobar(solicitud),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.field),
                  ),
                ),
                icon: ocupado
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: const Text('Aceptar psicólogo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(IconData icon, String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _panel({Key? key, required Widget child}) => Container(
    key: key,
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}
