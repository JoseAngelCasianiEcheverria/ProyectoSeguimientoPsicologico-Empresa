import 'package:flutter/material.dart';

import 'core/fechas.dart';
import 'core/iniciales.dart';
import 'core/panel_alertas.dart';
import 'models/alerta.dart';
import 'models/cita.dart';
import 'models/tarea.dart';
import 'psychologist_chat_screen.dart';
import 'repositories/psicologo_data_source.dart';
import 'shared/avisos.dart';
import 'theme/tokens.dart';


/// Ventana de analisis: siete dias de registro.
///
/// Es la misma que usa el motor de alertas de la base (media de 7 dias), y
/// la que usa la tira de fechas del Inicio.
const int _diasVentana = 7;

class PsychologistAlertsScreen extends StatefulWidget {
  const PsychologistAlertsScreen({super.key, this.embedded = false});

  /// `true` cuando la pantalla vive dentro de una pestaña del portal: no lleva
  /// su propio `Scaffold` ni boton de volver.
  final bool embedded;

  @override
  State<PsychologistAlertsScreen> createState() =>
      _PsychologistAlertsScreenState();
}

class _PsychologistAlertsScreenState extends State<PsychologistAlertsScreen> {
  int _selectedTab = 0;

  bool _cargando = true;
  String? _error;

  /// Alerta que se esta actualizando. Sus botones quedan deshabilitados
  /// mientras la base responde, para no mandar dos veces la misma orden.
  int? _alertaEnProceso;

  List<Alerta> _alertas = const <Alerta>[];
  List<Cita> _citas = const <Cita>[];
  List<SeguimientoDiario> _seguimiento = const <SeguimientoDiario>[];
  List<TareaRecomendada> _tareas = const <TareaRecomendada>[];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  /// Carga todo lo que la pantalla necesita.
  ///
  /// [mostrarCarga] se apaga al recargar despues de una accion: si no, la
  /// pantalla parpadea a "cargando" cada vez que se atiende una alerta.
  Future<void> _cargar({bool mostrarCarga = true}) async {
    if (mostrarCarga) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final fuente = PsicologoData.resolver();
      final id = await fuente.idPsicologo();

      // Las cuatro consultas van en paralelo: no dependen entre si y en un
      // movil cuatro esperas seguidas se notan.
      final alertasFuture = fuente.alertas(id);
      final citasFuture = fuente.agenda(id);
      final seguimientoFuture =
          fuente.seguimientoDePacientes(dias: _diasVentana);
      final tareasFuture = fuente.tareas(id);

      final alertas = await alertasFuture;
      final citas = await citasFuture;
      final seguimiento = await seguimientoFuture;
      final tareas = await tareasFuture;

      if (!mounted) return;
      setState(() {
        _alertas = PanelAlertas.ordenarPorGravedad(alertas);
        _citas = citas;
        _seguimiento = seguimiento;
        _tareas = tareas;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e is RepositoryException
            ? e.message
            : 'No se pudieron cargar las alertas.';
      });
    }
  }

  /// Atiende o descarta una alerta.
  ///
  /// Son las dos unicas acciones sobre `alerta` que hace la app: las alertas
  /// las crea el trigger de la base y el psicologo no las edita, las cierra.
  Future<void> _cambiarEstado(Alerta alerta, EstadoAlerta estado) async {
    setState(() => _alertaEnProceso = alerta.id);
    try {
      await PsicologoData.resolver().cambiarEstadoAlerta(alerta.id, estado);
      _mostrarAviso(estado == EstadoAlerta.atendida
          ? 'Alerta marcada como atendida.'
          : 'Alerta descartada.');
      await _cargar(mostrarCarga: false);
    } catch (e) {
      _mostrarAviso(
        e is RepositoryException ? e.message : 'No se pudo actualizar la alerta.',
      );
    } finally {
      if (mounted) setState(() => _alertaEnProceso = null);
    }
  }

  void _mostrarAviso(String mensaje) {
    if (!mounted) return;
    mostrarAviso(context, mensaje, color: AppColors.textPrimary);
  }

  /// Abre el chat con el paciente y deja la alerta como atendida.
  ///
  /// La alerta se cierra primero: si la base falla no se abre una conversacion
  /// que el psicologo creeria haber atendido.
  Future<void> _atenderAlerta(Alerta alerta) async {
    final fuente = PsicologoData.resolver();
    setState(() => _alertaEnProceso = alerta.id);
    try {
      // El id se pide en paralelo con el cambio de estado: son dos viajes a
      // la base y el chat debe abrir cuanto antes.
      final idFuture = fuente.idPsicologo();
      await fuente.cambiarEstadoAlerta(alerta.id, EstadoAlerta.atendida);
      final idPsicologo = await idFuture;
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PsychologistChatScreen(
            idPsicologo: idPsicologo,
            idPaciente: alerta.idPaciente,
            nombrePaciente: alerta.nombrePaciente ?? 'Paciente',
          ),
        ),
      );
      // Al volver se recarga el panel. Antes se recargaba antes de abrir el
      // chat y eso retrasaba la conversacion con cuatro consultas.
      if (!mounted) return;
      await _cargar(mostrarCarga: false);
    } catch (e) {
      _mostrarAviso(
        e is RepositoryException
            ? e.message
            : 'No se pudo abrir la conversación.',
      );
    } finally {
      if (mounted) setState(() => _alertaEnProceso = null);
    }
  }

  // ---------------------------------------------------------------------------
  // Datos derivados
  // ---------------------------------------------------------------------------

  /// Citas agrupadas por paciente, de la mas antigua a la mas reciente.
  Map<int, List<Cita>> get _citasPorPaciente {
    final mapa = <int, List<Cita>>{};
    for (final cita in _citas) {
      mapa.putIfAbsent(cita.idPaciente, () => <Cita>[]).add(cita);
    }
    for (final lista in mapa.values) {
      lista.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    }
    return mapa;
  }

  /// Ultima cita ya pasada y proxima cita futura de cada paciente.
  Map<int, _CitasExtremas> get _citasExtremas {
    final ahora = DateTime.now();
    final mapa = <int, _CitasExtremas>{};
    for (final entrada in _citasPorPaciente.entries) {
      Cita? ultima;
      Cita? proxima;
      for (final cita in entrada.value) {
        if (cita.fechaHora.isBefore(ahora)) {
          ultima = cita;
        } else {
          proxima ??= cita;
        }
      }
      mapa[entrada.key] = _CitasExtremas(ultima, proxima);
    }
    return mapa;
  }

  /// Dias del calendario en los que cada paciente registro su animo.
  Map<int, Set<DateTime>> get _diasConRegistro {
    final mapa = <int, Set<DateTime>>{};
    for (final registro in _seguimiento) {
      final dia = DateTime(
        registro.fecha.year,
        registro.fecha.month,
        registro.fecha.day,
      );
      mapa
          .putIfAbsent(registro.idPaciente, () => <DateTime>{})
          .add(dia);
    }
    return mapa;
  }

  /// Tareas abiertas por paciente.
  Map<int, int> get _tareasPendientes {
    final mapa = <int, int>{};
    for (final tarea in _tareas) {
      if (!tarea.pendiente) continue;
      mapa[tarea.idPaciente] = (mapa[tarea.idPaciente] ?? 0) + 1;
    }
    return mapa;
  }

  /// Nombre de cada paciente.
  ///
  /// Sale de las citas o de las alertas: son las dos unicas consultas que
  /// traen el nombre del paciente.
  Map<int, String> get _nombres {
    final mapa = <int, String>{};
    for (final cita in _citas) {
      final nombre = cita.nombrePaciente;
      if (nombre != null && nombre.isNotEmpty) {
        mapa[cita.idPaciente] = nombre;
      }
    }
    for (final alerta in _alertas) {
      final nombre = alerta.nombrePaciente;
      if (nombre != null && nombre.isNotEmpty) {
        mapa.putIfAbsent(alerta.idPaciente, () => nombre);
      }
    }
    return mapa;
  }

  /// Pacientes del panel: los que tienen cita, alerta o registro de animo.
  Set<int> get _pacientes {
    final ids = <int>{..._citasPorPaciente.keys};
    ids.addAll(_alertas.map((a) => a.idPaciente));
    ids.addAll(_seguimiento.map((s) => s.idPaciente));
    return ids;
  }

  /// Alertas abiertas por paciente.
  Map<int, List<Alerta>> get _alertasPorPaciente {
    final mapa = <int, List<Alerta>>{};
    for (final alerta in _alertas) {
      mapa.putIfAbsent(alerta.idPaciente, () => <Alerta>[]).add(alerta);
    }
    return mapa;
  }

  /// Porcentaje de pacientes que registraron cada uno de los ultimos 7 dias.
  List<int> get _registroPorDia {
    final hoy = DateTime.now();
    final dias = List<DateTime>.generate(
      _diasVentana,
      (i) => DateTime(hoy.year, hoy.month, hoy.day)
          .subtract(Duration(days: _diasVentana - 1 - i)),
    );
    final conteo = <DateTime, int>{};
    for (final registro in _seguimiento) {
      final dia = DateTime(
        registro.fecha.year,
        registro.fecha.month,
        registro.fecha.day,
      );
      conteo[dia] = (conteo[dia] ?? 0) + 1;
    }
    final total = _pacientes.length;
    if (total == 0) return List<int>.filled(_diasVentana, 0);
    return dias
        .map((dia) => ((conteo[dia] ?? 0) * 100 / total).round())
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Vista
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final contenido = SafeArea(
      top: widget.embedded,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 18),
                _buildTabs(),
                const SizedBox(height: 16),
                if (_selectedTab == 0) ...[
                  _buildAlertas(),
                  const SizedBox(height: 16),
                  _buildNotaMotor(),
                ] else if (_selectedTab == 1)
                  _buildSeguimiento()
                else
                  _buildMetricas(),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.embedded) return contenido;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: AppColors.background,
        title: const Text(
          'Alertas',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontFamily: 'serif',
          ),
        ),
      ),
      body: contenido,
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppSemanticColors.criticalBg,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Icon(Icons.power_settings_new_rounded, color: AppSemanticColors.criticalFg),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alertas Tempranas y Evolución',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'serif',
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Aquí ves a los pacientes que necesitan tu atención, según cómo han registrado su ánimo.',
                style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 13, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        children: [
          _tabButton(
            label: 'Alertas',
            index: 0,
            badge: _alertas.isEmpty ? null : '${_alertas.length}',
          ),
          _tabButton(label: 'Seguimiento', index: 1),
          _tabButton(label: 'Métricas', index: 2),
        ],
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required int index,
    String? badge,
  }) {
    final selected = _selectedTab == index;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          key: Key('alertsTab-$index'),
          borderRadius: BorderRadius.circular(4),
          onTap: () => setState(() => _selectedTab = index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.inkBlue : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.textSecondaryAlt2,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppSemanticColors.criticalFg,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 0: alertas
  // ---------------------------------------------------------------------------

  Widget _buildAlertas() {
    if (_cargando) {
      return const _EstadoCarga(mensaje: 'Cargando alertas...');
    }
    if (_error != null) {
      return _EstadoError(mensaje: _error!, onReintentar: _cargar);
    }
    if (_alertas.isEmpty) {
      return const _SurfaceCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.verified_outlined, color: AppColors.brand, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'No hay alertas por ahora. Aparecerá una si un paciente lleva tres días seguidos con ánimo bajo o si su ánimo cae mucho respecto a su semana.',
                style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 13, height: 1.45),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final alerta in _alertas) ...[
          _tarjetaAlerta(alerta),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _tarjetaAlerta(Alerta alerta) {
    final nombre = alerta.nombrePaciente ?? 'Paciente';
    final urgente = alerta.severidad.esUrgente;
    final procesando = _alertaEnProceso == alerta.id;

    return _AlertCard(
      key: Key('alerta-${alerta.id}'),
      initials: iniciales(nombre),
      patient: nombre,
      tag: _etiquetaTipo(alerta.tipo),
      tagColor: urgente ? AppSemanticColors.criticalFg : AppSemanticColors.warningFg,
      tagBackground: urgente ? AppSemanticColors.criticalBg : AppSemanticColors.warningBg,
      status: _etiquetaSeveridad(alerta.severidad),
      statusColor: urgente ? AppSemanticColors.criticalFg : AppSemanticColors.warningFg,
      severity: urgente ? _AlertSeverity.red : _AlertSeverity.amber,
        description: alerta.motivoClaro,
      footer: _pieDeAlerta(alerta),
      primaryAction: 'Marcar atendida',
      primaryIcon: Icons.check_rounded,
      primaryColor: AppColors.brand,
      primaryBackground: AppSemanticColors.successBg,
      secondaryAction: 'Descartar',
      secondaryIcon: Icons.close_rounded,
      secondaryColor: AppColors.textSecondaryAlt2,
      tertiaryAction: 'Atender alerta',
      tertiaryIcon: Icons.forum_outlined,
      onPrimaryAction:
          procesando ? null : () => _cambiarEstado(alerta, EstadoAlerta.atendida),
      onSecondaryAction:
          procesando ? null : () => _cambiarEstado(alerta, EstadoAlerta.descartada),
      onTertiaryAction: procesando ? null : () => _atenderAlerta(alerta),
    );
  }

  /// Datos de la cita anterior y la siguiente del paciente.
  List<_FooterInfo> _pieDeAlerta(Alerta alerta) {
    final pie = <_FooterInfo>[
      _FooterInfo(
        icon: Icons.history_rounded,
        text: 'Detectada: ${tiempoRelativo(alerta.fechaAlerta)}',
      ),
    ];

    final extremas = _citasExtremas[alerta.idPaciente];
    if (extremas == null) return pie;

    final ultima = extremas.ultima;
    if (ultima != null) {
      pie.add(_FooterInfo(
        icon: Icons.event_busy_outlined,
        text: 'Última cita: ${tiempoRelativo(ultima.fechaHora)}',
      ));
    }
    final proxima = extremas.proxima;
    if (proxima != null) {
      pie.add(_FooterInfo(
        icon: Icons.event_available_outlined,
        text: 'Próxima: ${tiempoRelativo(proxima.fechaHora)}',
      ));
    } else {
      pie.add(const _FooterInfo(
        icon: Icons.event_busy_outlined,
        text: 'Sin próxima cita agendada',
        color: AppSemanticColors.criticalFg,
      ));
    }
    return pie;
  }

  /// Texto corto del tipo de alerta, para la etiqueta de la tarjeta.
  String _etiquetaTipo(TipoAlerta tipo) => switch (tipo) {
        TipoAlerta.animoBajoConsecutivo => 'ÁNIMO BAJO',
        TipoAlerta.caidaSostenida => 'CAÍDA SOSTENIDA',
      };

  /// Encabezado de la tarjeta, segun la severidad real.
  String _etiquetaSeveridad(Severidad severidad) => switch (severidad.valorBase) {
        'CRITICA' => 'ALERTA ROJA • CRÍTICA',
        'ALTA' => 'ALERTA ROJA • PRIORIDAD INMEDIATA',
        'MEDIA' => 'ALERTA ÁMBAR • PRIORIDAD MODERADA',
        _ => 'ALERTA ÁMBAR • PRIORIDAD BAJA',
      };

  /// Explica de donde salen las alertas.
  ///
  /// Antes este bloque prometia un pre-aviso a un equipo de guardia que no
  /// existe en el sistema. Ahora dice la verdad: las reglas son las del motor
  /// de la base.
  Widget _buildNotaMotor() {
    return Container(
      key: const Key('clinicalSafetyProtocol'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, color: AppColors.brand, size: 17),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Cómo se generan estas alertas',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Revisamos el ánimo que registran tus pacientes. Si alguien lleva tres días seguidos por debajo de 20 puntos, o su ánimo cae un 40 % respecto a su promedio de la última semana, aparece una alerta asignada a ti.',
            style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 12, height: 1.55),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: seguimiento
  // ---------------------------------------------------------------------------

  Widget _buildSeguimiento() {
    if (_cargando) {
      return const _EstadoCarga(mensaje: 'Cargando seguimiento...');
    }
    if (_error != null) {
      return _EstadoError(mensaje: _error!, onReintentar: _cargar);
    }

    final filas = _filasDeSeguimiento();
    if (filas.isEmpty) {
      return const _SurfaceCard(
        child: Text(
          'Todavía no hay pacientes en tu panel.',
          style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 13),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PageHeading(
          title: 'Seguimiento de pacientes',
          subtitle: 'Registro de ánimo, tareas pendientes y próxima cita.',
        ),
        const SizedBox(height: 12),
        _SurfaceCard(
          child: Column(
            children: [
              for (var i = 0; i < filas.length; i++) ...[
                if (i > 0) const Divider(height: 20, color: AppColors.border),
                _FollowUpRow(
                  key: Key('seguimiento-${filas[i].idPaciente}'),
                  initials: iniciales(filas[i].nombre),
                  patient: filas[i].nombre,
                  detail: filas[i].detalle,
                  badge: filas[i].badge,
                  color: filas[i].color,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<_FilaSeguimiento> _filasDeSeguimiento() {
    final hoy = DateTime.now();
    final nombres = _nombres;
    final diasPorPaciente = _diasConRegistro;
    final tareasPorPaciente = _tareasPendientes;
    final extremas = _citasExtremas;
    final alertasPorPaciente = _alertasPorPaciente;

    final filas = <_FilaSeguimiento>[];
    for (final id in _pacientes) {
      final dias = diasPorPaciente[id] ?? const <DateTime>{};
      final sinRegistro = PanelAlertas.diasSinRegistro(dias, hoy);
      final adherencia =
          PanelAlertas.porcentajeAdherencia(dias.length, _diasVentana);
      final tareas = tareasPorPaciente[id] ?? 0;
      final alertas = alertasPorPaciente[id] ?? const <Alerta>[];

      final detalles = <String>[];
      if (sinRegistro == 0) {
        detalles.add('Registro al día');
      } else {
        detalles.add(
          '$sinRegistro ${sinRegistro == 1 ? 'día' : 'días'} sin registro',
        );
      }
      if (tareas > 0) {
        detalles.add(
          '$tareas ${tareas == 1 ? 'tarea' : 'tareas'} '
          '${tareas == 1 ? 'pendiente' : 'pendientes'}',
        );
      }
      final proxima = extremas[id]?.proxima;
      detalles.add(
        proxima == null
            ? 'Sin próxima cita'
            : 'Próxima cita ${tiempoRelativo(proxima.fechaHora).toLowerCase()}',
      );
      if (alertas.isNotEmpty) {
        detalles.add(
          '${alertas.length} ${alertas.length == 1 ? 'alerta abierta' : 'alertas abiertas'}',
        );
      }

      final urgente = alertas.any((a) => a.severidad.esUrgente);
      filas.add(_FilaSeguimiento(
        idPaciente: id,
        nombre: nombres[id] ?? 'Paciente',
        detalle: detalles.join(' · '),
        badge: '$adherencia% adherencia',
        color: urgente
            ? AppSemanticColors.criticalFg
            : sinRegistro >= 3
                ? AppSemanticColors.warningFg
                : AppColors.brand,
        urgente: urgente,
        diasSinRegistro: sinRegistro,
      ));
    }

    // Primero lo que exige atencion: alertas urgentes y luego quien lleva mas
    // dias sin registrar.
    filas.sort((a, b) {
      if (a.urgente != b.urgente) return a.urgente ? -1 : 1;
      return b.diasSinRegistro.compareTo(a.diasSinRegistro);
    });
    return filas;
  }

  // ---------------------------------------------------------------------------
  // Tab 2: metricas
  // ---------------------------------------------------------------------------

  Widget _buildMetricas() {
    if (_cargando) {
      return const _EstadoCarga(mensaje: 'Cargando métricas...');
    }
    if (_error != null) {
      return _EstadoError(mensaje: _error!, onReintentar: _cargar);
    }

    final pacientes = _pacientes.length;
    final conAlertaAlta = _pacientesConAlertaSeveridad(Severidad.alta);
    final conAlertaMedia = _pacientesConAlertaSeveridad(Severidad.media) -
        conAlertaAlta;
    final sinAlerta = pacientes - conAlertaAlta - conAlertaMedia;
    final adherencia = _adherenciaPromedio();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PageHeading(
          title: 'Métricas clínicas',
          subtitle: 'Indicadores del panel de pacientes activos.',
        ),
        const SizedBox(height: 12),
        _SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _LargeMetric(
                      value: '$pacientes',
                      label: 'Pacientes en el panel',
                    ),
                  ),
                  Expanded(
                    child: _LargeMetric(
                      value: '$adherencia%',
                      label: 'Registro diario',
                    ),
                  ),
                  Expanded(
                    child: _LargeMetric(
                      value: '${_alertas.length}',
                      label: 'Alertas abiertas',
                    ),
                  ),
                ],
              ),
              const Divider(height: 22, color: AppColors.border),
              _buildDistribution(
                conAlertaAlta: conAlertaAlta,
                conAlertaMedia: conAlertaMedia,
                sinAlerta: sinAlerta,
                total: pacientes,
              ),
              const Divider(height: 22, color: AppColors.border),
              _buildAdherenceChart(),
            ],
          ),
        ),
      ],
    );
  }

  /// Reparto de los pacientes segun su alerta mas grave.
  Widget _buildDistribution({
    required int conAlertaAlta,
    required int conAlertaMedia,
    required int sinAlerta,
    required int total,
  }) {
    int porcentaje(int cantidad) =>
        total == 0 ? 0 : (cantidad * 100 / total).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Estado del panel',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _MetricBadge(
              text: 'Corte ${_diasVentana}d',
              foreground: AppColors.brand,
              background: AppSemanticColors.successBg,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _DistributionTile(
                percentage: '${porcentaje(conAlertaAlta)}%',
                label: 'Alerta\nalta',
                color: AppSemanticColors.criticalFg,
                background: AppSemanticColors.criticalBg,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DistributionTile(
                percentage: '${porcentaje(conAlertaMedia)}%',
                label: 'Alerta\nmoderada',
                color: AppSemanticColors.warningFg,
                background: AppSemanticColors.warningBg,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DistributionTile(
                percentage: '${porcentaje(sinAlerta)}%',
                label: 'Sin\nalerta',
                color: AppColors.brand,
                background: AppSemanticColors.successBg,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Registro de animo de los ultimos 7 dias.
  ///
  /// Cada barra es el porcentaje de pacientes del panel que registro ese dia.
  Widget _buildAdherenceChart() {
    final valores = _registroPorDia;
    final hoy = DateTime.now();
    const nombresDias = ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];
    final etiquetas = List<String>.generate(
      _diasVentana,
      (i) => nombresDias[
          (DateTime(hoy.year, hoy.month, hoy.day)
                      .subtract(Duration(days: _diasVentana - 1 - i))
                      .weekday -
                  1) %
              7],
    );
    final promedio = valores.isEmpty
        ? 0
        : (valores.reduce((a, b) => a + b) / valores.length).round();
    final sobreMeta = valores.where((v) => v >= 70).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Registro diario de ánimo',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Cuántos pacientes registraron su ánimo cada día',
                    style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _MetricBadge(
              text: 'Promedio\n$promedio%',
              foreground: AppColors.brand,
              background: AppSemanticColors.successBg,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 142,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < valores.length; i++)
                      Expanded(
                        child: _BarColumn(
                          value: valores[i],
                          label: etiquetas[i],
                          color: valores[i] >= 70
                              ? AppSemanticColors.chartPrimary[0]
                              : AppSemanticColors.chartSecondary[1],
                          destacado: valores[i] < 70,
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 14, color: AppColors.border),
              Row(
                children: [
                  Icon(Icons.circle, size: 8, color: AppSemanticColors.chartPrimary[0]),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Meta de registro: >70%',
                      style: TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 11),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '$sobreMeta de ${valores.length} días con ánimo de 70 o más',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: AppColors.brand,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Pacientes con una alerta de severidad [severidad] o peor.
  int _pacientesConAlertaSeveridad(Severidad severidad) {
    final ids = <int>{};
    for (final alerta in _alertas) {
      if (alerta.severidad.indice >= severidad.indice) {
        ids.add(alerta.idPaciente);
      }
    }
    return ids.length;
  }

  /// Adherencia promedio del panel.
  int _adherenciaPromedio() {
    final diasPorPaciente = _diasConRegistro;
    final pacientes = _pacientes;
    if (pacientes.isEmpty) return 0;
    var suma = 0;
    for (final id in pacientes) {
      final dias = diasPorPaciente[id] ?? const <DateTime>{};
      suma += PanelAlertas.porcentajeAdherencia(dias.length, _diasVentana);
    }
    return (suma / pacientes.length).round();
  }
}

/// Ultima cita pasada y proxima cita futura de un paciente.
class _CitasExtremas {
  const _CitasExtremas(this.ultima, this.proxima);

  final Cita? ultima;
  final Cita? proxima;
}

/// Una fila del tablero de seguimiento.
class _FilaSeguimiento {
  const _FilaSeguimiento({
    required this.idPaciente,
    required this.nombre,
    required this.detalle,
    required this.badge,
    required this.color,
    required this.urgente,
    required this.diasSinRegistro,
  });

  final int idPaciente;
  final String nombre;
  final String detalle;
  final String badge;
  final Color color;
  final bool urgente;
  final int diasSinRegistro;
}

enum _AlertSeverity { red, amber }

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    super.key,
    required this.initials,
    required this.patient,
    required this.tag,
    required this.tagColor,
    required this.tagBackground,
    required this.status,
    required this.statusColor,
    required this.severity,
    required this.description,
    this.footer = const [],
    required this.primaryAction,
    required this.primaryIcon,
    required this.secondaryAction,
    required this.secondaryIcon,
    required this.onPrimaryAction,
    required this.onSecondaryAction,
    this.tertiaryAction,
    this.tertiaryIcon,
    this.onTertiaryAction,
    this.primaryColor = AppColors.inkBlue,
    this.primaryBackground = AppColors.inkBlue,
    this.secondaryColor = AppColors.textPrimary,
  });

  final String initials;
  final String patient;
  final String tag;
  final Color tagColor;
  final Color tagBackground;
  final String status;
  final Color statusColor;
  final _AlertSeverity severity;
  final String description;
  final List<_FooterInfo> footer;
  final String primaryAction;
  final IconData primaryIcon;
  final String secondaryAction;
  final IconData secondaryIcon;

  /// `null` deja el boton deshabilitado: se usa mientras la base responde.
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onSecondaryAction;
  final Color primaryColor;
  final Color primaryBackground;
  final Color secondaryColor;

  /// Accion opcional entre el boton principal y "Descartar".
  final String? tertiaryAction;
  final IconData? tertiaryIcon;
  final VoidCallback? onTertiaryAction;

  @override
  Widget build(BuildContext context) {
    final isRed = severity == _AlertSeverity.red;
    final accent = isRed ? AppSemanticColors.criticalFg : AppSemanticColors.warningFg;
    final background = isRed ? AppSemanticColors.criticalBg : AppSemanticColors.warningBg;
    final compact = MediaQuery.sizeOf(context).width < 480;
    final patientDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          patient,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'serif',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Icon(Icons.circle, size: 6, color: statusColor),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .2,
                ),
              ),
            ),
          ],
        ),
      ],
    );
    final patientHeader = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InitialTile(initials: initials, color: accent, background: background),
        const SizedBox(width: 10),
        Expanded(child: patientDetails),
      ],
    );
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) ...[
            patientHeader,
            const SizedBox(height: 7),
            Align(
              alignment: Alignment.centerRight,
              child: _MetricBadge(
                text: tag,
                foreground: tagColor,
                background: tagBackground,
              ),
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InitialTile(
                  initials: initials,
                  color: accent,
                  background: background,
                ),
                const SizedBox(width: 10),
                Expanded(child: patientDetails),
                const SizedBox(width: 6),
                _MetricBadge(
                  text: tag,
                  foreground: tagColor,
                  background: tagBackground,
                ),
              ],
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: background,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        isRed
                            ? Icons.trending_down_rounded
                            : Icons.warning_amber_rounded,
                        color: accent,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        description,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
                if (footer.isNotEmpty) ...[
                  const Divider(height: 18, color: AppColors.border),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < footer.length; index++) ...[
                        if (index > 0) const SizedBox(height: 6),
                        footer[index],
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: onPrimaryAction,
              style: FilledButton.styleFrom(
                backgroundColor: primaryBackground,
                foregroundColor: primaryColor == AppColors.brand
                    ? AppColors.brand
                    : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: primaryBackground == AppSemanticColors.successBg
                      ? const BorderSide(color: AppSemanticColors.successFg)
                      : BorderSide.none,
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(primaryIcon, size: 17),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      primaryAction,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          if (tertiaryAction != null) ...[
            SizedBox(
              height: 40,
              child: OutlinedButton(
                onPressed: onTertiaryAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brand,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.brand),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (tertiaryIcon != null) ...[
                      Icon(tertiaryIcon, size: 17),
                      const SizedBox(width: 7),
                    ],
                    Flexible(
                      child: Text(
                        tertiaryAction!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 7),
          ],
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: onSecondaryAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: secondaryColor,
                backgroundColor: secondaryColor == AppColors.textSecondaryAlt2
                    ? AppColors.backgroundSoft
                    : Colors.white,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(secondaryIcon, size: 17),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      secondaryAction,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstadoCarga extends StatelessWidget {
  const _EstadoCarga({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensaje,
              style: const TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstadoError extends StatelessWidget {
  const _EstadoError({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final Future<void> Function() onReintentar;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppSemanticColors.criticalFg, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  mensaje,
                  style: const TextStyle(
                    color: AppColors.textSecondaryAlt2,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: onReintentar,
              child: const Text('Reintentar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterInfo extends StatelessWidget {
  const _FooterInfo({
    required this.icon,
    required this.text,
    this.color = AppColors.textSecondaryAlt2,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: TextStyle(color: color, fontSize: 11, height: 1.3),
          ),
        ),
      ],
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(5),
      ),
      child: child,
    );
  }
}

class _InitialTile extends StatelessWidget {
  const _InitialTile({
    required this.initials,
    required this.color,
    required this.background,
  });

  final String initials;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({
    required this.text,
    required this.foreground,
    required this.background,
  });

  final String text;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: foreground.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DistributionTile extends StatelessWidget {
  const _DistributionTile({
    required this.percentage,
    required this.label,
    required this.color,
    required this.background,
  });

  final String percentage;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: color.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            percentage,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: color, fontSize: 9, height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    required this.value,
    required this.label,
    required this.color,
    required this.destacado,
  });

  final int value;
  final String label;
  final Color color;

  /// `true` cuando la barra queda por debajo de la meta: se pinta de ambar.
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '$value%',
            style: TextStyle(
              color: destacado ? AppSemanticColors.warningFg : AppColors.brand,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: value / 100,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              color: destacado ? AppSemanticColors.warningFg : AppColors.textSecondaryAlt2,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }
}

class _FollowUpRow extends StatelessWidget {
  const _FollowUpRow({
    super.key,
    required this.initials,
    required this.patient,
    required this.detail,
    required this.badge,
    required this.color,
  });

  final String initials;
  final String patient;
  final String detail;
  final String badge;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final fondo = color == AppSemanticColors.criticalFg
        ? AppSemanticColors.criticalBg
        : color == AppColors.brand
            ? AppSemanticColors.successBg
            : AppSemanticColors.warningBg;
    return Row(
      children: [
        _InitialTile(
          initials: initials,
          color: color,
          background: fondo,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                patient,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                style: const TextStyle(
                  color: AppColors.textSecondaryAlt2,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _MetricBadge(
          text: badge,
          foreground: color,
          background: fondo,
        ),
      ],
    );
  }
}

class _LargeMetric extends StatelessWidget {
  const _LargeMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.brand,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondaryAlt2, fontSize: 10),
        ),
      ],
    );
  }
}
