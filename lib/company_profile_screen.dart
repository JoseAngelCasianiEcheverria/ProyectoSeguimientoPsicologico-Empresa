import 'package:flutter/material.dart';

import 'package:mindjora_clinica/company_shared.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _green = Color(0xFF2F5D4E);
const _page = Color(0xFFF4F5F2);

class CompanyProfileScreen extends StatefulWidget {
  const CompanyProfileScreen({super.key, this.service});

  final CompanyService? service;

  @override
  State<CompanyProfileScreen> createState() => _CompanyProfileScreenState();
}

class _CompanyProfileScreenState extends State<CompanyProfileScreen> {
  late final CompanyService _service = widget.service ?? CompanyService();

  EmpresaResumen? _empresa;
  int _empleados = 0;
  String? _correo;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final empresa = await _service.miEmpresa();
      final trabajadores = await _service.trabajadores();
      final correo = await _service.correoAdmin();
      if (!mounted) return;
      setState(() {
        _empresa = empresa;
        _empleados = trabajadores.length;
        _correo = correo;
        _error = null;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No pudimos cargar el perfil de la empresa.';
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        title: const Text('Perfil de la empresa'),
        backgroundColor: _page,
        foregroundColor: _ink,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_cargando)
                    const Center(child: CircularProgressIndicator(color: _green))
                  else if (_error != null)
                    CompanyCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(_error!, style: const TextStyle(color: _ink)),
                          const SizedBox(height: 12),
                          FilledButton(
                            key: const Key('companyProfileRetryButton'),
                            onPressed: () {
                              setState(() => _cargando = true);
                              _cargar();
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: _green,
                            ),
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    _buildHeader(),
                    const SizedBox(height: 14),
                    _buildGeneralInfo(),
                    const SizedBox(height: 14),
                    _buildAdminInfo(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final empresa = _empresa;
    return CompanyCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: const Text(
              'M',
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'serif',
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empresa?.nombre ?? 'Empresa',
                  key: const Key('companyProfileName'),
                  style: const TextStyle(
                    color: _ink,
                    fontFamily: 'serif',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    CompanyTag(
                      label: empresa?.codigo ?? '',
                      color: _green,
                      strong: true,
                    ),
                    CompanyTag(
                      key: const Key('companyProfileEmployeeCount'),
                      label: '$_empleados empleados',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralInfo() {
    final empresa = _empresa;
    final fecha = empresa?.fechaRegistro;
    final fechaTexto = fecha == null
        ? '—'
        : '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-'
            '${fecha.day.toString().padLeft(2, '0')}';
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Información general',
            style: TextStyle(
              color: _ink,
              fontFamily: 'serif',
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _fila('Código único', empresa?.codigo ?? '—',
              const Key('companyProfileCode')),
          _fila('NIT / Tax ID', empresa?.nit ?? '—', const Key('companyProfileNit')),
          _fila('Sector', empresa?.sector ?? '—', const Key('companyProfileSector')),
          _fila(
            'Teléfono de contacto',
            empresa?.telefono ?? '—',
            const Key('companyProfilePhone'),
          ),
          _fila('Licencias', '${empresa?.cantidad ?? 0}',
              const Key('companyProfileLicenses')),
          _fila('Fecha de registro', fechaTexto, const Key('companyProfileDate')),
          _fila(
            'Descripción',
            (empresa?.descripcion ?? '').isEmpty
                ? 'Sin descripción'
                : empresa!.descripcion,
            const Key('companyProfileDescription'),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminInfo() {
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Administrador',
            style: TextStyle(
              color: _ink,
              fontFamily: 'serif',
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _fila(
            'Correo',
            _correo ?? '—',
            const Key('companyProfileEmail'),
          ),
          _fila('Rol en la empresa', 'ADMINISTRADOR', const Key('companyProfileRole')),
        ],
      ),
    );
  }

  Widget _fila(String etiqueta, String valor, Key key) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            valor,
            key: key,
            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
