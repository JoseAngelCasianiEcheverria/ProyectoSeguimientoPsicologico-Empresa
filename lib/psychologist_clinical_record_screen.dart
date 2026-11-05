import 'package:flutter/material.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/models/ficha_clinica.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';
import 'package:mindjora_clinica/shared/avisos.dart';
import 'package:mindjora_clinica/shared/widgets/app_input.dart';
import 'package:mindjora_clinica/shared/widgets/surfaces.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

const _page = Color(0xFFF8F9F6);

/// Ficha clinica de una cita (RF11).
///
/// Una nota por cita: notas de la sesion, diagnostico definitivo y plan
/// terapeutico. Todo se guarda en `nota_clinica` (migracion 18), que solo ve el
/// psicologo que atendio la cita y el administrador.
class PsychologistClinicalRecordScreen extends StatefulWidget {
  const PsychologistClinicalRecordScreen({super.key, required this.cita});

  final Cita cita;

  @override
  State<PsychologistClinicalRecordScreen> createState() =>
      _PsychologistClinicalRecordScreenState();
}

class _PsychologistClinicalRecordScreenState
    extends State<PsychologistClinicalRecordScreen> {
  final _notas = TextEditingController();
  final _diagnostico = TextEditingController();
  final _plan = TextEditingController();

  FichaClinica? _guardada;
  bool _cargando = true;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _notas.addListener(_alCambiar);
    _diagnostico.addListener(_alCambiar);
    _plan.addListener(_alCambiar);
    _cargar();
  }

  @override
  void dispose() {
    _notas.dispose();
    _diagnostico.dispose();
    _plan.dispose();
    super.dispose();
  }

  void _alCambiar() => setState(() {});

  String get _notasGuardadas => _guardada?.notas ?? '';
  String get _diagnosticoGuardado => _guardada?.diagnosticoDefinitivo ?? '';
  String get _planGuardado => _guardada?.planTerapeutico ?? '';

  /// Hay cambios sin guardar respecto a lo que vino de la base.
  bool get _sucio =>
      _notas.text != _notasGuardadas ||
      _diagnostico.text != _diagnosticoGuardado ||
      _plan.text != _planGuardado;

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final ficha = await PsicologoData.resolver().fichaDeCita(widget.cita.id);
      if (!mounted) return;
      _aplicar(ficha);
      setState(() => _cargando = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e is RepositoryException
            ? e.message
            : 'No se pudo cargar la ficha clinica.';
      });
    }
  }

  void _aplicar(FichaClinica? ficha) {
    _guardada = ficha;
    _notas.text = ficha?.notas ?? '';
    _diagnostico.text = ficha?.diagnosticoDefinitivo ?? '';
    _plan.text = ficha?.planTerapeutico ?? '';
  }

  void _showNotice(String message) => mostrarAviso(context, message);

  Future<void> _guardar() async {
    if (_guardando) return;
    setState(() => _guardando = true);
    try {
      final ficha = FichaClinica(
        idCita: widget.cita.id,
        notas: _notas.text.trim(),
        diagnosticoDefinitivo: _diagnostico.text.trim(),
        planTerapeutico: _plan.text.trim(),
        actualizadoEn: _guardada?.actualizadoEn,
      );
      await PsicologoData.resolver().guardarFicha(ficha);
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _guardada = ficha.copyWith(actualizadoEn: DateTime.now());
      });
      _showNotice('Ficha clinica guardada.');
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      _showNotice(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      _showNotice('No se pudo guardar la ficha. Intenta de nuevo.');
    }
  }

  void _descartar() {
    setState(() => _aplicar(_guardada));
  }

  Future<void> _confirmarSalida() async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Tienes cambios sin guardar'),
        content: const Text(
          'Si sales ahora, lo escrito en la ficha se pierde.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Seguir editando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Salir sin guardar'),
          ),
        ],
      ),
    );
    if (salir == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_sucio || _guardando,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_guardando) _confirmarSalida();
      },
      child: Scaffold(
        backgroundColor: _page,
        appBar: AppBar(
          backgroundColor: _page,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: const Text('Ficha clinica'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _contenido(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenido() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: AppSemanticColors.criticalFg,
                size: 28,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton(onPressed: _cargar, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezado(),
          const SizedBox(height: AppSpacing.lg),
          AppTextArea(
            label: 'Notas de la sesion',
            fieldKey: const Key('notasField'),
            controller: _notas,
            hintText: 'Que se trabajo, como respondio la persona...',
            enabled: !_guardando,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextArea(
            label: 'Diagnostico definitivo',
            fieldKey: const Key('diagnosticoField'),
            controller: _diagnostico,
            hintText: 'Impresion diagnostica de esta cita',
            enabled: !_guardando,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextArea(
            label: 'Plan terapeutico',
            fieldKey: const Key('planField'),
            controller: _plan,
            hintText: 'Proximos pasos, tareas y seguimiento',
            enabled: !_guardando,
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _sucio && !_guardando ? _descartar : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppComponentMetrics.buttonHeight),
                  ),
                  child: const Text('Descartar'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: _sucio && !_guardando ? _guardar : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    minimumSize: const Size(0, AppComponentMetrics.buttonHeight),
                  ),
                  child: _guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar ficha'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _encabezado() {
    final cita = widget.cita;
    final nombre = cita.nombrePaciente ?? 'Paciente';
    final fecha = cita.fechaHora;
    final fechaTexto =
        '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/${fecha.year} '
        '${fecha.hour.toString().padLeft(2, '0')}:'
        '${fecha.minute.toString().padLeft(2, '0')}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nombre, style: AppTypography.h2),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$fechaTexto · ${cita.modalidad.etiqueta}',
            style: AppTypography.caption,
          ),
          if (cita.motivoConsulta case final motivo?) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(motivo, style: AppTypography.body),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            _guardada == null
                ? 'Sin ficha previa para esta cita.'
                : 'Ficha guardada previamente.',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}
