import 'package:flutter/material.dart';
import 'package:mindjora_clinica/psychologist_alerts_screen.dart';
import 'package:mindjora_clinica/psychologist_clinical_record_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';
import 'package:mindjora_clinica/shared/avisos.dart';
import 'package:mindjora_clinica/shared/widgets/app_header.dart';
import 'package:mindjora_clinica/shared/widgets/app_scaffold.dart';
import 'package:mindjora_clinica/shared/widgets/surfaces.dart';
import 'package:mindjora_clinica/theme/tokens.dart';


/// Centro de notificaciones in-app del psicologo.
///
/// No hay push ni estado "leida" en la base: la lista se arma en cada apertura
/// con datos reales. Reutiliza las consultas que ya existen, sin tablas nuevas.
class PsychologistNotificationsScreen extends StatefulWidget {
  const PsychologistNotificationsScreen({super.key});

  @override
  State<PsychologistNotificationsScreen> createState() =>
      _PsychologistNotificationsScreenState();
}

class _PsychologistNotificationsScreenState
    extends State<PsychologistNotificationsScreen> {
  List<_Aviso> _avisos = const <_Aviso>[];
  int _alertas = 0;
  int _citas = 0;
  int _criticos = 0;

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
      final fuente = PsicologoData.resolver();
      final id = await fuente.idPsicologo();
      final ahora = DateTime.now();

      final alertas = await fuente.alertas(id);
      final citas = await fuente.agenda(
        id,
        desde: ahora,
        hasta: ahora.add(const Duration(hours: 48)),
      );
      final seguimiento = await fuente.seguimientoDePacientes(dias: 7);

      final avisos = <_Aviso>[
        for (final alerta in alertas)
          _Aviso(
            fecha: alerta.fechaAlerta,
            icono: Icons.warning_amber_rounded,
            titulo: 'Alerta ${alerta.severidad.etiqueta} · '
                '${alerta.nombrePaciente ?? 'Paciente'}',
            detalle: alerta.motivoClaro,
            color: AppSemanticColors.criticalFg,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PsychologistAlertsScreen(),
                ),
              );
            },
          ),
        for (final cita in citas.where((c) => c.estado.ocupaSlot))
          _Aviso(
            fecha: cita.fechaHora,
            icono: Icons.event_outlined,
            titulo: 'Cita · ${cita.nombrePaciente ?? 'Paciente'}',
            detalle: '${_hora(cita.fechaHora)} · ${cita.modalidad.etiqueta}',
            color: AppColors.inkBlue,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PsychologistClinicalRecordScreen(cita: cita),
                ),
              );
            },
          ),
        for (final registro in seguimiento.where((s) => s.esCritico))
          _Aviso(
            fecha: registro.fecha,
            icono: Icons.monitor_heart_outlined,
            titulo: 'Seguimiento crítico · Paciente ${registro.idPaciente}',
            detalle: 'Ánimo ${registro.nivelAnimo ?? '--'} de 100'
                '${registro.comentarios == null ? '' : ' · ${registro.comentarios}'}',
            color: AppSemanticColors.warningFg,
            conHora: false,
            onTap: () {
              mostrarAviso(
                context,
                'Seguimiento diario del paciente ${registro.idPaciente}: Ánimo ${registro.nivelAnimo ?? '--'}/100.',
              );
            },
          ),
      ]..sort((a, b) => b.fecha.compareTo(a.fecha));

      if (!mounted) return;
      setState(() {
        _avisos = avisos;
        _alertas = alertas.length;
        _citas = citas.where((c) => c.estado.ocupaSlot).length;
        _criticos = seguimiento.where((s) => s.esCritico).length;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e is RepositoryException
            ? e.message
            : 'No se pudieron cargar las notificaciones.';
      });
    }
  }

  static String _hora(DateTime fecha) =>
      '${fecha.hour.toString().padLeft(2, '0')}:'
      '${fecha.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      header: AppHeader(
        title: 'Centro de notificaciones',
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _cargar,
            icon: const Icon(Icons.sync_rounded),
          ),
        ],
        translucent: false,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: _cuerpo(),
          ),
        ),
      ),
    );
  }

  Widget _cuerpo() {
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
              OutlinedButton(
                onPressed: _cargar,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    final hoy = <_Aviso>[];
    final proximas = <_Aviso>[];
    final antes = <_Aviso>[];
    final ahora = DateTime.now();
    for (final aviso in _avisos) {
      final grupo = _grupo(aviso.fecha, ahora);
      switch (grupo) {
        case 0:
          hoy.add(aviso);
        case 1:
          proximas.add(aviso);
        default:
          antes.add(aviso);
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: _Contador(
                valor: _alertas,
                etiqueta: 'Alertas',
                color: AppSemanticColors.criticalFg,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Contador(
                valor: _citas,
                etiqueta: 'Próximas 48 h',
                color: AppColors.inkBlue,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Contador(
                valor: _criticos,
                etiqueta: 'Críticos',
                color: AppSemanticColors.warningFg,
              ),
            ),
          ],
        ),
        if (_avisos.isEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Sin notificaciones',
            message: 'No tienes alertas abiertas, citas en las próximas '
                '48 horas ni seguimientos pendientes.',
          ),
        ],
        _seccion('Hoy', hoy),
        _seccion('Próximas', proximas),
        _seccion('Antes', antes),
      ],
    );
  }

  /// 0 = hoy, 1 = futuro, 2 = pasado.
  static int _grupo(DateTime fecha, DateTime ahora) {
    final dia = DateTime(fecha.year, fecha.month, fecha.day);
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    if (dia == hoy) return 0;
    return dia.isAfter(hoy) ? 1 : 2;
  }

  Widget _seccion(String titulo, List<_Aviso> avisos) {
    if (avisos.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: titulo),
        for (final aviso in avisos) ...[
          _TarjetaAviso(aviso: aviso),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _Aviso {
  const _Aviso({
    required this.fecha,
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.color,
    this.conHora = true,
    this.onTap,
  });

  final DateTime fecha;
  final IconData icono;
  final String titulo;
  final String detalle;
  final Color color;

  /// Las citas y alertas llevan hora; un registro diario es solo una fecha.
  final bool conHora;
  final VoidCallback? onTap;
}

class _TarjetaAviso extends StatelessWidget {
  const _TarjetaAviso({required this.aviso});

  final _Aviso aviso;

  @override
  Widget build(BuildContext context) {
    final momento = aviso.conHora
        ? _PsychologistNotificationsScreenState._hora(aviso.fecha)
        : '${aviso.fecha.day.toString().padLeft(2, '0')}/'
            '${aviso.fecha.month.toString().padLeft(2, '0')}';
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: aviso.onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(aviso.icono, color: aviso.color, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(aviso.titulo, style: AppTypography.h4),
                const SizedBox(height: AppSpacing.xxs),
                Text(aviso.detalle, style: AppTypography.body),
                const SizedBox(height: AppSpacing.xxs),
                Text(momento, style: AppTypography.caption),
              ],
            ),
          ),
          if (aviso.onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondaryAlt2,
              size: 20,
            ),
          ],
        ],
      ),
    );
  }
}
class _Contador extends StatelessWidget {
  const _Contador({
    required this.valor,
    required this.etiqueta,
    required this.color,
  });

  final int valor;
  final String etiqueta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$valor',
            style: AppTypography.h1.copyWith(color: color),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(etiqueta, style: AppTypography.caption),
        ],
      ),
    );
  }
}
