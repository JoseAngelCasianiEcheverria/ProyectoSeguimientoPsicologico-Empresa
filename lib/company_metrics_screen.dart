import 'package:flutter/material.dart';

import 'package:mindjora_clinica/company_shared.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

/// Métrica de pacientes atendidos y edición de horarios de los psicólogos
/// pertenecientes a la empresa. Solo muestra agregados, nunca datos clínicos.
class CompanyMetricsScreen extends StatefulWidget {
  const CompanyMetricsScreen({super.key, this.service});

  final CompanyService? service;

  @override
  State<CompanyMetricsScreen> createState() => _CompanyMetricsScreenState();
}

class _CompanyMetricsScreenState extends State<CompanyMetricsScreen> {
  late final CompanyService _service = widget.service ?? CompanyService();

  final TextEditingController _inicio = TextEditingController();
  final TextEditingController _fin = TextEditingController();
  List<({int idPsicologo, String nombre, int total})> _metricas = const [];
  List<PsicologoParaNomina> _psicologos = const [];
  int? _seleccionado;
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _inicio.dispose();
    _fin.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final metricas = await _service.pacientesAtendidos();
      final psicologos = await _service.psicologosParaNomina();
      if (!mounted) return;
      setState(() {
        _metricas = metricas;
        _psicologos = psicologos;
        _seleccionado = psicologos.isEmpty ? null : psicologos.first.idUsuario;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _avisar('No pudimos cargar las métricas.');
    }
  }

  Future<void> _guardarHorario() async {
    if (_guardando) return;
    final inicio = DateTime.tryParse(_inicio.text.trim());
    final fin = DateTime.tryParse(_fin.text.trim());
    final id = _seleccionado;
    if (id == null || inicio == null || fin == null) {
      _avisar('Elige un psicólogo y escribe fechas válidas.');
      return;
    }
    setState(() => _guardando = true);
    try {
      await _service.guardarHorarios(id, [(inicio: inicio, fin: fin)]);
      if (!mounted) return;
      _avisar('Horario guardado.');
    } catch (e) {
      _avisar('No se pudo guardar el horario: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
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
      backgroundColor: const Color(0xFFF4F5F2),
      appBar: AppBar(
        key: const Key('companyMetricsAppBar'),
        backgroundColor: const Color(0xFFF4F5F2),
        foregroundColor: const Color(0xFF24313A),
        title: const Text('Rendimiento y horarios'),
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
                  CompanyCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Pacientes atendidos (últimos 30 días)',
                          style: TextStyle(
                            color: Color(0xFF24313A),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_cargando)
                          const Center(child: CircularProgressIndicator())
                        else if (_metricas.isEmpty)
                          const Text(
                            'No hay psicólogos con citas completadas.',
                            style: TextStyle(color: Color(0xFF5D6A72)),
                          )
                        else
                          for (final fila in _metricas)
                            Padding(
                              key: Key('companyMetric_${fila.idPsicologo}'),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Expanded(child: Text(fila.nombre)),
                                  Text(
                                    '${fila.total}',
                                    key: Key(
                                      'companyMetricTotal_${fila.idPsicologo}',
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF2F5D4E),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  CompanyCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Horarios de psicólogos',
                          style: TextStyle(
                            color: Color(0xFF24313A),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Los cambios sobrescriben los horarios futuros que '
                          'el psicólogo cargó en su portal.',
                          style: TextStyle(
                            color: Color(0xFF5D6A72),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButton<int>(
                          key: const Key('companySchedulePsychologist'),
                          value: _seleccionado,
                          hint: const Text('Selecciona un psicólogo'),
                          isExpanded: true,
                          items: [
                            for (final p in _psicologos)
                              DropdownMenuItem<int>(
                                value: p.idUsuario,
                                child: Text(p.nombre),
                              ),
                          ],
                          onChanged: (valor) =>
                              setState(() => _seleccionado = valor),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const Key('companyScheduleInicioField'),
                          controller: _inicio,
                          decoration: const InputDecoration(
                            labelText: 'Inicio (ISO 8601)',
                            hintText: '2026-12-20T09:00:00Z',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const Key('companyScheduleFinField'),
                          controller: _fin,
                          decoration: const InputDecoration(
                            labelText: 'Fin (ISO 8601)',
                            hintText: '2026-12-20T10:00:00Z',
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          key: const Key('companyScheduleSaveButton'),
                          onPressed: _guardando ? null : _guardarHorario,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF2F5D4E),
                          ),
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Guardar horario'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
