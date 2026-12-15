import 'package:flutter/material.dart';

import 'package:mindjora_clinica/company_metrics_screen.dart';
import 'package:mindjora_clinica/company_profile_screen.dart';
import 'package:mindjora_clinica/company_requests_screen.dart';
import 'package:mindjora_clinica/company_shared.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _green = Color(0xFF2F5D4E);
const _page = Color(0xFFF4F5F2);
const _soft = Color(0xFFEEF0EC);

class CompanyDashboardScreen extends StatefulWidget {
  const CompanyDashboardScreen({super.key, this.onLogout, this.service});

  final VoidCallback? onLogout;
  final CompanyService? service;

  @override
  State<CompanyDashboardScreen> createState() => _CompanyDashboardScreenState();
}

class _CompanyDashboardScreenState extends State<CompanyDashboardScreen> {
  late final CompanyService _service = widget.service ?? CompanyService();

  EmpresaResumen? _empresa;
  List<TrabajadorEmpresa> _trabajadores = const [];
  bool _cargando = true;
  String? _error;
  final Set<int> _borrando = <int>{};
  final Set<int> _cambiandoEstado = <int>{};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final empresa = await _service.miEmpresa();
      final trabajadores = await _service.trabajadores();
      if (!mounted) return;
      setState(() {
        _empresa = empresa;
        _trabajadores = trabajadores;
        _error = null;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No pudimos cargar los datos de la empresa.';
        _cargando = false;
      });
    }
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _cambiarEstado(TrabajadorEmpresa trabajador) async {
    if (_cambiandoEstado.contains(trabajador.id)) return;
    final nuevo = trabajador.estado == 'ACTIVO' ? 'INACTIVO' : 'ACTIVO';
    setState(() => _cambiandoEstado.add(trabajador.id));
    try {
      await _service.cambiarEstadoTrabajador(trabajador.id, nuevo);
      if (!mounted) return;
      setState(() {
        _trabajadores = _trabajadores
            .map(
              (t) => t.id == trabajador.id
                  ? TrabajadorEmpresa(
                      id: t.id,
                      idUsuario: t.idUsuario,
                      nombre: t.nombre,
                      email: t.email,
                      puesto: t.puesto,
                      salario: t.salario,
                      estado: nuevo,
                    )
                  : t,
            )
            .toList();
      });
      _avisar('${trabajador.nombre} ahora está $nuevo.');
    } catch (e) {
      _avisar('No se pudo cambiar el estado: $e');
    } finally {
      if (mounted) setState(() => _cambiandoEstado.remove(trabajador.id));
    }
  }

  String _formatCop(double valor) {
    final digits = valor.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return '\$${buffer.toString()} COP';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 16 : 40,
                vertical: 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 16),
                      if (_cargando)
                        const Center(
                          child: CircularProgressIndicator(color: _green),
                        )
                      else if (_error != null)
                        CompanyCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(_error!, style: const TextStyle(color: _ink)),
                              const SizedBox(height: 12),
                              FilledButton(
                                key: const Key('companyRetryButton'),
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
                        _buildCompanyCard(),
                        const SizedBox(height: 14),
                        _buildActions(),
                        const SizedBox(height: 22),
                        _buildWorkersSection(),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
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
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text(
                  'Mindjora',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _green,
                    fontFamily: 'serif',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Flexible(child: CompanyTag(label: 'PORTAL EMPRESA')),
            ],
          ),
        ),
        IconButton(
          key: const Key('companyProfileButton'),
          tooltip: 'Perfil de la empresa',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CompanyProfileScreen(service: _service),
            ),
          ),
          icon: const Icon(Icons.apartment_outlined, color: _green),
        ),
        IconButton(
          key: const Key('companyLogoutButton'),
          tooltip: 'Cerrar sesión',
          onPressed: () {
            if (widget.onLogout != null) {
              widget.onLogout!();
            } else {
              _avisar('No se pudo cerrar la sesión.');
            }
          },
          icon: const Icon(Icons.logout_rounded, color: _green),
        ),
      ],
    );
  }

  Widget _buildCompanyCard() {
    final empresa = _empresa;
    final nombre = empresa?.nombre ?? 'Empresa';
    final codigo = empresa?.codigo ?? '';
    final cantidad = empresa?.cantidad ?? 0;
    return CompanyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            nombre,
            key: const Key('companyDashboardName'),
            style: const TextStyle(
              color: _ink,
              fontFamily: 'serif',
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CompanyTag(label: codigo, color: _green, strong: true),
              CompanyTag(label: '$cantidad licencias'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('companyAceptarPsicologoButton'),
                onPressed: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => CompanyRequestsScreen(service: _service),
                    ),
                  );
                  if (mounted) _cargar();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.how_to_reg_outlined, size: 18),
                label: const Text('Aceptar psicólogos'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('companyAgregarNominaButton'),
                onPressed: _mostrarAgregar,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _green,
                  side: const BorderSide(color: _green),
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: const Text('Agregar a nómina'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const Key('companyMetricsButton'),
          onPressed: () async {
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => CompanyMetricsScreen(service: _service),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: _green,
            side: const BorderSide(color: _green),
            minimumSize: const Size.fromHeight(48),
          ),
          icon: const Icon(Icons.insights_outlined, size: 18),
          label: const Text('Rendimiento y horarios'),
        ),
      ],
    );
  }

  Widget _buildWorkersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Trabajadores',
                style: TextStyle(
                  color: _ink,
                  fontFamily: 'serif',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            CompanyTag(
              label:
                  '${_trabajadores.where((t) => t.estado == 'ACTIVO').length} activos',
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_trabajadores.isEmpty)
          const CompanyCard(
            child: Text(
              'No hay trabajadores en la nómina. Acepta psicólogos o agrega '
              'uno manualmente.',
              style: TextStyle(color: _muted, fontSize: 13),
            ),
          )
        else
          for (final trabajador in _trabajadores) ...[
            _workerCard(trabajador),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _workerCard(TrabajadorEmpresa trabajador) {
    final iniciales = trabajador.nombre
        .split(' ')
        .where((parte) => parte.isNotEmpty)
        .take(2)
        .map((parte) => parte[0].toUpperCase())
        .join();
    final borrando = _borrando.contains(trabajador.id);
    return CompanyCard(
      key: Key('workerCard_${trabajador.id}'),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: _soft,
            child: Text(
              iniciales,
              style: const TextStyle(
                color: _green,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trabajador.nombre,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    trabajador.puesto,
                    if (trabajador.email != null && trabajador.email!.isNotEmpty)
                      trabajador.email!,
                  ].join(' · '),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                InkWell(
                  key: Key('workerSalary_${trabajador.id}'),
                  onTap: () => _mostrarSalario(trabajador),
                  child: Text(
                    _formatCop(trabajador.salario),
                    style: const TextStyle(
                      color: _green,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                CompanyTag(
                  key: Key('workerState_${trabajador.id}'),
                  label: trabajador.estado,
                  color: trabajador.estado == 'ACTIVO' ? _green : _muted,
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('toggleWorker_${trabajador.id}'),
            tooltip: trabajador.estado == 'ACTIVO'
                ? 'Inactivar trabajador'
                : 'Activar trabajador',
            onPressed: _cambiandoEstado.contains(trabajador.id)
                ? null
                : () => _cambiarEstado(trabajador),
            icon: Icon(
              trabajador.estado == 'ACTIVO'
                  ? Icons.pause_circle_outline
                  : Icons.play_circle_outline,
              color: _green,
            ),
          ),
          IconButton(
            key: Key('deleteWorker_${trabajador.id}'),
            tooltip: 'Eliminar trabajador',
            onPressed: borrando ? null : () => _confirmarBorrado(trabajador),
            icon: borrando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline_rounded, color: _errorColor),
          ),
        ],
      ),
    );
  }

  Future<void> _mostrarAgregar() async {
    late final List<PsicologoParaNomina> candidatos;
    try {
      candidatos = await _service.psicologosParaNomina();
    } catch (_) {
      _avisar('No pudimos cargar los psicólogos verificados.');
      return;
    }
    if (!mounted) return;
    if (candidatos.isEmpty) {
      _avisar('No hay psicólogos verificados pendientes de agregar.');
      return;
    }

    final salario = TextEditingController();
    final formKey = GlobalKey<FormState>();
    PsicologoParaNomina? seleccionado;
    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Agregar a nómina'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Selecciona un psicólogo verificado de la empresa:',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
                const SizedBox(height: 8),
                for (final candidato in candidatos)
                  ListTile(
                    key: Key('nominaCandidate_${candidato.idUsuario}'),
                    selected: seleccionado?.idUsuario == candidato.idUsuario,
                    selectedTileColor: _soft,
                    leading: const Icon(Icons.psychology_outlined, color: _green),
                    title: Text(candidato.nombre),
                    subtitle: Text(
                      [
                        if (candidato.titulo != null) candidato.titulo!,
                        if (candidato.email != null) candidato.email!,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => setDialogState(() => seleccionado = candidato),
                  ),
                const SizedBox(height: 8),
                Form(
                  key: formKey,
                  child: TextFormField(
                    key: const Key('newWorkerSalaryField'),
                    controller: salario,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Salario mensual',
                    ),
                    validator: (v) {
                      final valor = double.tryParse((v ?? '').trim());
                      if (valor == null || valor < 0) {
                        return 'Ingresa un salario válido.';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              key: const Key('saveNewWorkerButton'),
              onPressed: seleccionado == null
                  ? null
                  : () {
                      if (!formKey.currentState!.validate()) return;
                      Navigator.of(dialogContext).pop(true);
                    },
              style: FilledButton.styleFrom(backgroundColor: _green),
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    final salarioTexto = salario.text;
    salario.dispose();
    if (resultado != true || !mounted || seleccionado == null) return;
    final candidato = seleccionado!;
    try {
      await _service.agregarTrabajador(
        nombre: candidato.nombre,
        email: candidato.email ?? '',
        salario: double.parse(salarioTexto.trim()),
        puesto: 'PSICOLOGO',
      );
      await _cargar();
      if (!mounted) return;
      _avisar('${candidato.nombre} agregado a la nómina.');
    } catch (e) {
      if (!mounted) return;
      _avisar('No se pudo agregar el trabajador: $e');
    }
  }

  Future<void> _mostrarSalario(TrabajadorEmpresa trabajador) async {
    final control = TextEditingController(
      text: trabajador.salario.toStringAsFixed(0),
    );
    final formKey = GlobalKey<FormState>();
    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Salario de ${trabajador.nombre}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            key: const Key('editWorkerSalaryField'),
            controller: control,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Salario mensual (COP)'),
            validator: (v) {
              final valor = double.tryParse((v ?? '').trim());
              if (valor == null || valor < 0) return 'Ingresa un salario válido.';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('saveWorkerSalaryButton'),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(dialogContext).pop(true);
            },
            style: FilledButton.styleFrom(backgroundColor: _green),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (resultado != true || !mounted) return;
    try {
      await _service.actualizarSalario(
        trabajador.id,
        double.parse(control.text.trim()),
      );
      await _cargar();
      if (!mounted) return;
      _avisar('Salario actualizado.');
    } catch (e) {
      if (!mounted) return;
      _avisar('No se pudo actualizar el salario: $e');
    }
  }

  Future<void> _confirmarBorrado(TrabajadorEmpresa trabajador) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar trabajador'),
        content: Text('¿Eliminar a ${trabajador.nombre} de la nómina?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmDeleteWorkerButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _errorColor),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _borrando.add(trabajador.id));
    try {
      await _service.eliminarTrabajador(trabajador.id);
      await _cargar();
      if (!mounted) return;
      _avisar('Trabajador eliminado.');
    } catch (e) {
      if (!mounted) return;
      _avisar('No se pudo eliminar el trabajador: $e');
    } finally {
      if (mounted) {
        setState(() => _borrando.remove(trabajador.id));
      }
    }
  }
}

const _errorColor = Color(0xFF9B5D50);
