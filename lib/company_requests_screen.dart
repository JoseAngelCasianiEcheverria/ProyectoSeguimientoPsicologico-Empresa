import 'package:flutter/material.dart';

import 'package:mindjora_clinica/company_shared.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

/// Solicitudes de alta de psicologo pendientes de revision, dentro del portal
/// de empresa. La aprobacion la concede la base a traves de la RPC; esta
/// pantalla solo muestra datos y llama al servicio.
class CompanyRequestsScreen extends StatefulWidget {
  const CompanyRequestsScreen({super.key, this.service});

  final CompanyService? service;

  @override
  State<CompanyRequestsScreen> createState() => _CompanyRequestsScreenState();
}

class _CompanyRequestsScreenState extends State<CompanyRequestsScreen> {
  late final CompanyService _service = widget.service ?? CompanyService();

  List<SolicitudPsicologo> _solicitudes = const [];
  bool _cargando = true;
  String? _error;
  final Set<int> _aprobando = <int>{};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final filas = await _service.solicitudesPendientes();
      if (!mounted) return;
      setState(() {
        _solicitudes = filas;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No pudimos cargar las solicitudes.';
        _cargando = false;
      });
    }
  }

  Future<void> _aprobar(SolicitudPsicologo solicitud) async {
    if (_aprobando.contains(solicitud.idUsuario)) return;
    setState(() => _aprobando.add(solicitud.idUsuario));
    try {
      await _service.aprobar(solicitud.idUsuario);
      if (!mounted) return;
      setState(() => _solicitudes = _solicitudes
          .where((s) => s.idUsuario != solicitud.idUsuario)
          .toList());
      _avisar('Solicitud de ${solicitud.nombre} aprobada.');
    } catch (e) {
      _avisar('No se pudo aprobar la solicitud: $e');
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
      appBar: AppBar(
        title: const Text('Aceptar psicólogos'),
        backgroundColor: const Color(0xFFF4F5F2),
        foregroundColor: const Color(0xFF24313A),
      ),
      backgroundColor: const Color(0xFFF4F5F2),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CompanyCard(
                    child: Text(
                      'Solicitudes pendientes de validación documental. '
                      'Al aprobar, la base concede el rol de psicólogo.',
                      style: TextStyle(color: Color(0xFF5D6A72), fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_cargando)
                    const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF2F5D4E),
                      ),
                    )
                  else if (_error != null)
                    CompanyCard(child: Text(_error!))
                  else if (_solicitudes.isEmpty)
                    const CompanyCard(
                      child: Text('No hay solicitudes pendientes.'),
                    )
                  else
                    ..._solicitudes.map(_fila),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fila(SolicitudPsicologo solicitud) {
    final ocupado = _aprobando.contains(solicitud.idUsuario);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CompanyCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              solicitud.nombre,
              style: const TextStyle(
                color: Color(0xFF24313A),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (solicitud.titulo != null) solicitud.titulo!,
                if (solicitud.colegiatura != null)
                  'Colegiatura: ${solicitud.colegiatura}',
                if (solicitud.codigoEmpresa != null)
                  'Empresa: ${solicitud.codigoEmpresa}',
              ].join(' · '),
              style: const TextStyle(color: Color(0xFF5D6A72), fontSize: 12),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: Key('aprobarPsicologo_${solicitud.idUsuario}'),
                onPressed: ocupado ? null : () => _aprobar(solicitud),
                icon: ocupado
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded, size: 18),
                label: const Text('Aceptar psicólogo'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2F5D4E),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
