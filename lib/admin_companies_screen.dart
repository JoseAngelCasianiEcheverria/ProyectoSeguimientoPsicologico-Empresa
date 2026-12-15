import 'package:flutter/material.dart';

import 'package:mindjora_clinica/design_system.dart' show AppRadius;
import 'package:mindjora_clinica/repositories/admin_service.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

/// Aprobación de empresas registradas por el administrador global.
class AdminCompaniesScreen extends StatefulWidget {
  const AdminCompaniesScreen({super.key, required this.service});

  final AdminService service;

  @override
  State<AdminCompaniesScreen> createState() => _AdminCompaniesScreenState();
}

class _AdminCompaniesScreenState extends State<AdminCompaniesScreen> {
  List<SolicitudEmpresaPendiente> _empresas = const [];
  final Set<int> _procesando = <int>{};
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
      final filas = await widget.service.empresasPendientes();
      if (!mounted) return;
      setState(() {
        _empresas = filas;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No pudimos cargar las empresas pendientes.';
        _cargando = false;
      });
    }
  }

  Future<void> _revisar(SolicitudEmpresaPendiente empresa, bool aprobar) async {
    if (_procesando.contains(empresa.id)) return;
    setState(() => _procesando.add(empresa.id));
    try {
      await widget.service.aprobarEmpresa(empresa.id, aprobar);
      if (!mounted) return;
      setState(() {
        _empresas = _empresas.where((f) => f.id != empresa.id).toList();
      });
      _avisar(aprobar
          ? 'Empresa ${empresa.nombre} aprobada.'
          : 'Empresa ${empresa.nombre} rechazada.');
    } catch (e) {
      _avisar('No se pudo revisar la empresa: $e');
    } finally {
      if (mounted) setState(() => _procesando.remove(empresa.id));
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
        key: const Key('adminCompaniesAppBar'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        title: const Text('Empresas pendientes'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_cargando)
                  const Center(child: CircularProgressIndicator())
                else if (_error != null)
                  Text(_error!)
                else if (_empresas.isEmpty)
                  const Text('No hay empresas pendientes.')
                else
                  for (final empresa in _empresas) _tarjeta(empresa),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tarjeta(SolicitudEmpresaPendiente empresa) {
    final ocupado = _procesando.contains(empresa.id);
    return Card(
      key: Key('adminCompany_${empresa.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(empresa.nombre, style: AppTypography.h3),
            const SizedBox(height: 6),
            Text(
              [
                if (empresa.codigo != null) 'Código: ${empresa.codigo}',
                if (empresa.nit != null) 'NIT: ${empresa.nit}',
                if (empresa.cantidad != null) '${empresa.cantidad} licencias',
              ].join(' · '),
              style: AppTypography.micro.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  key: Key('adminCompanyReject_${empresa.id}'),
                  onPressed: ocupado ? null : () => _revisar(empresa, false),
                  child: const Text('Rechazar'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  key: Key('adminCompanyApprove_${empresa.id}'),
                  onPressed: ocupado ? null : () => _revisar(empresa, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.field),
                    ),
                  ),
                  child: const Text('Aprobar empresa'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
