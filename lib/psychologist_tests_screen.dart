/// Bateria de tests psicometricos del psicologo.
///
/// El psicologo no aplica los instrumentos: elige uno del catalogo y lo asigna
/// al paciente como tarea. El paciente lo completa desde su portal y el
/// resultado queda en la ficha clinica de la cita.
library;

import 'package:flutter/material.dart';

import 'models/analisis_ia.dart';
import 'repositories/psicologo_data_source.dart';
import 'shared/avisos.dart';
import 'shared/widgets/app_badge.dart';
import 'shared/widgets/app_buttons.dart';
import 'shared/widgets/app_header.dart';
import 'shared/widgets/app_scaffold.dart';
import 'shared/widgets/app_select.dart';
import 'shared/widgets/loading_state.dart';
import 'shared/widgets/surfaces.dart';
import 'tests/instrumentos_test.dart';
import 'theme/tokens.dart';

IconData _iconoDominio(String dominio) => switch (dominio) {
      'Depresión' => Icons.psychology_outlined,
      'Ansiedad' => Icons.air_rounded,
      'Estrés' => Icons.bolt_outlined,
      'TDA-TDAH' => Icons.moving_outlined,
      'Autismo' => Icons.hub_outlined,
      _ => Icons.assignment_outlined,
    };

AppBadgeTone _tonoDominio(String dominio) => switch (dominio) {
      'Depresión' => AppBadgeTone.info,
      'Ansiedad' => AppBadgeTone.brand,
      'Estrés' => AppBadgeTone.warning,
      'TDA-TDAH' => AppBadgeTone.neutral,
      'Autismo' => AppBadgeTone.success,
      _ => AppBadgeTone.neutral,
    };

/// Catalogo de instrumentos.
class PsychologistTestsScreen extends StatelessWidget {
  const PsychologistTestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      header: AppHeader(
        title: 'Tests psicométricos',
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        translucent: false,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: <Widget>[
            const SectionHeader(
              title: 'Instrumentos',
              overline: 'BATERÍA CLÍNICA',
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final instrumento in instrumentos) ...<Widget>[
              _TarjetaInstrumento(
                instrumento: instrumento,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AsignarTestScreen(
                        instrumento: instrumento,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
            const Text(
              'El psicólogo asigna el instrumento al paciente; él lo completa '
              'desde su portal. Los enunciados se transcribieron de los PDF de '
              'la carpeta TESTS PSICOLOGICOS.',
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaInstrumento extends StatelessWidget {
  const _TarjetaInstrumento({required this.instrumento, required this.onTap});

  final InstrumentoTest instrumento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.backgroundSoft2,
              borderRadius: BorderRadius.circular(AppRadii.standard),
            ),
            child: Icon(
              _iconoDominio(instrumento.dominio),
              color: AppColors.brand,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(instrumento.nombre, style: AppTypography.h4),
                    const SizedBox(width: AppSpacing.sm),
                    AppBadge(
                      instrumento.dominio,
                      tone: _tonoDominio(instrumento.dominio),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${instrumento.total} ítems · 0 a ${instrumento.maximo} '
                  'puntos',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondaryAlt2,
          ),
        ],
      ),
    );
  }
}

class _PacienteOpcion {
  const _PacienteOpcion({required this.id, required this.nombre});

  final int id;
  final String nombre;
}

/// Asignacion del instrumento a un paciente del psicologo.
class AsignarTestScreen extends StatefulWidget {
  const AsignarTestScreen({required this.instrumento, super.key});

  final InstrumentoTest instrumento;

  @override
  State<AsignarTestScreen> createState() => _AsignarTestScreenState();
}

class _AsignarTestScreenState extends State<AsignarTestScreen> {
  List<_PacienteOpcion> _pacientes = const <_PacienteOpcion>[];
  _PacienteOpcion? _paciente;
  bool _cargando = true;
  bool _asignando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarPacientes();
  }

  Future<void> _cargarPacientes() async {
    try {
      final fuente = PsicologoData.resolver();
      final id = await fuente.idPsicologo();
      final citas = await fuente.agenda(
        id,
        desde: DateTime.now().subtract(const Duration(days: 90)),
      );
      final vistos = <int, _PacienteOpcion>{};
      for (final cita in citas) {
        vistos.putIfAbsent(
          cita.idPaciente,
          () => _PacienteOpcion(
            id: cita.idPaciente,
            nombre: cita.nombrePaciente ?? 'Paciente ${cita.idPaciente}',
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _pacientes = vistos.values.toList(growable: false);
        _cargando = false;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _cargando = false;
      });
    }
  }

  Future<void> _asignar() async {
    final paciente = _paciente;
    if (paciente == null) return;
    setState(() {
      _asignando = true;
      _error = null;
    });
    try {
      final fuente = PsicologoData.resolver();
      await fuente.asignarTestComoTarea(
        idPsicologo: await fuente.idPsicologo(),
        idPaciente: paciente.id,
        instrumento: widget.instrumento.codigo,
      );
      if (!mounted) return;
      mostrarAviso(context, 'Test asignado a ${paciente.nombre}.');
      Navigator.of(context).maybePop();
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _asignando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final test = widget.instrumento;
    return AppScaffold(
      header: AppHeader(
        title: test.nombre,
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        translucent: false,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: <Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(test.dominio.toUpperCase(),
                      style: AppTypography.overline),
                  const SizedBox(height: AppSpacing.xs),
                  Text(test.nombre, style: AppTypography.h2),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${test.total} ítems · 0 a ${test.maximo} puntos',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(test.instruccion, style: AppTypography.body),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_cargando)
              const AppLoadingState(message: 'Buscando pacientes...')
            else if (_pacientes.isEmpty)
              const Text(
                'No hay pacientes con citas recientes para asignar el test.',
                style: AppTypography.caption,
              )
            else ...<Widget>[
              AppSelect<_PacienteOpcion>(
                label: 'Asignar al paciente',
                hint: 'Elige el paciente',
                value: _paciente,
                options: <AppSelectOption<_PacienteOpcion>>[
                  for (final paciente in _pacientes)
                    AppSelectOption<_PacienteOpcion>(
                      value: paciente,
                      label: paciente.nombre,
                    ),
                ],
                onChanged: (valor) => setState(() => _paciente = valor),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Asignar como tarea',
                icon: Icons.assignment_turned_in_outlined,
                loading: _asignando,
                expand: true,
                onPressed: _paciente == null || _asignando ? null : _asignar,
              ),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: AppTypography.body.copyWith(
                  color: AppSemanticColors.criticalFg,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            const Text(
              'El paciente lo completa desde su portal. El resultado se verá '
              'en la ficha clínica de su cita.',
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class TarjetaAnalisis extends StatelessWidget {
  const TarjetaAnalisis({required this.analisis, super.key});

  final AnalisisIa analisis;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.backgroundAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.auto_awesome_outlined,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text(
                  'Sugerencia para la sesión',
                  style: AppTypography.h4,
                ),
              ),
              AppBadge(
                analisis.prioridad,
                tone: analisis.esUrgente
                    ? AppBadgeTone.critical
                    : AppBadgeTone.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(analisis.resumen, style: AppTypography.body),
          if (analisis.sugerencias.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final sugerencia in analisis.sugerencias)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('• ', style: AppTypography.body),
                    Expanded(
                      child: Text(sugerencia, style: AppTypography.body),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Sugerencia de apoyo: no reemplaza el juicio clínico.',
            style: AppTypography.micro,
          ),
        ],
      ),
    );
  }
}
