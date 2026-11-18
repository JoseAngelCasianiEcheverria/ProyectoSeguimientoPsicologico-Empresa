import 'package:flutter/material.dart';
import 'package:mindjora_clinica/psychologist_alerts_screen.dart';
import 'package:mindjora_clinica/psychologist_clinical_record_screen.dart';
import 'package:mindjora_clinica/psychologist_notifications_screen.dart';
import 'package:mindjora_clinica/psychologist_practice_settings_screen.dart';
import 'package:mindjora_clinica/psychologist_profile_screen.dart';
import 'package:mindjora_clinica/psychologist_tests_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';
import 'package:mindjora_clinica/shared/avisos.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/iniciales.dart';
import 'core/videollamada.dart';
import 'models/alerta.dart';
import 'models/cita.dart';
import 'models/perfil_psicologo.dart';
import 'theme/portal_psicologo_theme.dart';
import 'theme/tokens.dart';


class PsychologistHomeScreen extends StatefulWidget {
  const PsychologistHomeScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<PsychologistHomeScreen> createState() => _PsychologistHomeScreenState();
}

class _PsychologistHomeScreenState extends State<PsychologistHomeScreen> {
  int _selectedDayOffset = 0;

  /// Pestaña visible del portal. Se construye de forma perezosa: una pestaña
  /// solo se arma cuando se visita, así su pantalla no consulta la base antes
  /// de tiempo (alertas y perfil cargan por su cuenta).
  int _tab = 0;
  final Set<int> _visitadas = <int>{0};

  // Estado de la carga. Antes estas pantallas tenian los datos escritos a mano
  // en el codigo; ahora se piden a la capa de datos, y hace falta un estado
  // para cuando todavia no llego, cuando fallo, o cuando no hay nada.
  List<Cita> _citas = const <Cita>[];
  List<Alerta> _alertas = const <Alerta>[];

  /// Encabezado de la pantalla. Antes lo traia escrito en el widget
  /// ("Dra. Yani Casiani", "Reg. Nac. 8421"), asi que con otro psicologo
  /// moria mostrando datos falsos. Ahora sale de la base.
  PerfilPsicologo? _perfil;

  bool _cargando = true;
  String? _error;

  /// Id de la cita cuyo estado se esta guardando, si hay una en curso.
  int? _cambiandoCita;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cambiarTab(int indice) {
    if (indice == _tab) return;
    final veniaDeDatos = _tab == 2 || _tab == 3;
    setState(() {
      _tab = indice;
      _visitadas.add(indice);
    });
    // Perfil y alertas escriben datos: al volver a Inicio los contadores y el
    // nombre del encabezado pueden haber cambiado.
    if (indice == 0 && veniaDeDatos) _cargar();
  }

  void _irAAgenda() => _cambiarTab(1);

  void _irAAlertas() => _cambiarTab(2);

  void _irAPerfil() => _cambiarTab(3);

  void _openTestsInfo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PsychologistTestsScreen()),
    );
  }

  Future<void> _abrirVideollamada(Cita cita) async {
    final uri = Uri.parse(enlaceVideollamada(cita.idPsicologo));
    final abierto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abierto && mounted) {
      _showNotice('No se pudo abrir la videollamada.');
    }
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final fuente = PsicologoData.resolver();
      final id = await fuente.idPsicologo();

      // El encabezado va aparte: si el perfil falla, la agenda sigue siendo
      // util. Un error aqui no debe vaciar la pantalla.
      //
      // Se atrapa cualquier excepcion, no solo `RepositoryException`: el
      // encabezado es cosmetico y no tiene por que tumbar el panel.
      PerfilPsicologo? perfil;
      try {
        perfil = await fuente.perfil(id);
      } catch (_) {
        perfil = null;
      }

      // El rango tiene que cubrir los 5 dias que ofrece la tira de fechas.
      // Con 24 horas, la cita de manana no salia y la tira no podia filtrar.
      final desde = DateTime.now();
      final hasta = DateTime(
        _today.year,
        _today.month,
        _today.day,
      ).add(const Duration(days: 5));
      final citas = await fuente.agenda(id, desde: desde, hasta: hasta);
      final alertas = await fuente.alertas(id);
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _citas = citas;
        _alertas = alertas;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e is RepositoryException
            ? e.message
            : 'No se pudieron cargar los datos.';
      });
    }
  }
  static const _weekdayNames = [
    'LUN',
    'MAR',
    'MIÉ',
    'JUE',
    'VIE',
    'SÁB',
    'DOM',
  ];

  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  void _showNotice(String message) =>
      mostrarAviso(context, message, color: AppColors.textPrimary);

  /// Confirmar, completar o cancelar una cita.
  ///
  /// Cancelar pide confirmacion: es la unica transicion que no se deshace
  /// desde la app. Despues de escribir se recarga la agenda para que el
  /// estado mostrado sea el de la base y no el que se supuso.
  Future<void> _cambiarEstadoCita(Cita cita, EstadoCita estado) async {
    if (estado == EstadoCita.cancelada) {
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (contexto) => AlertDialog(
          title: const Text('Cancelar cita'),
          content: Text(
            '¿Cancelar la cita de ${cita.nombrePaciente ?? 'el paciente'} '
            'a las ${_hora(cita.fechaHora)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(contexto, false),
              child: const Text('Volver'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(contexto, true),
              child: const Text('Cancelar cita'),
            ),
          ],
        ),
      );
      if (confirmado != true || !mounted) return;
    }

    setState(() => _cambiandoCita = cita.id);
    try {
      await PsicologoData.resolver().cambiarEstadoCita(cita.id, estado);
      if (!mounted) return;
      _showNotice(switch (estado) {
        EstadoCita.confirmada => 'Cita confirmada.',
        EstadoCita.completada => 'Cita marcada como realizada.',
        EstadoCita.cancelada => 'Cita cancelada.',
        EstadoCita.pendiente => 'Cita marcada como pendiente.',
      });
      await _cargar();
    } on RepositoryException catch (e) {
      if (!mounted) return;
      _showNotice(e.message);
    } finally {
      if (mounted) setState(() => _cambiandoCita = null);
    }
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PsychologistNotificationsScreen(),
      ),
    );
  }

  void _openFicha(Cita cita) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PsychologistClinicalRecordScreen(cita: cita),
      ),
    );
  }

  /// Primera cita del paciente en la agenda cargada.
  ///
  /// La ficha clinica es por cita y una alerta solo trae el id del paciente,
  /// asi que se usa su cita mas antigua como referencia. Si no aparece en la
  /// agenda no se inventa una ficha.
  Cita? _citaDePaciente(int idPaciente) {
    final propias = _citas.where((c) => c.idPaciente == idPaciente).toList()
      ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return propias.isEmpty ? null : propias.first;
  }

  void _openPracticeSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PsychologistPracticeSettingsScreen(
          // La pantalla de practica ofrece "Mi perfil", y desde ahi tambien
          // se puede cerrar sesion: el cierre lo resuelve el navegador raiz.
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  Future<void> _openProfile() async {
    _irAPerfil();
  }

  Future<void> _openAlerts() async {
    _irAAlertas();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: portalTheme(context),
      child: Scaffold(
        backgroundColor: PortalColors.canvas,
        body: IndexedStack(
          index: _tab,
          children: [
            for (var i = 0; i < 4; i++)
              _visitadas.contains(i) ? _tabView(i) : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: _PortalNav(
          selectedIndex: _tab,
          onDestinationSelected: _cambiarTab,
        ),
      ),
    );
  }

  Widget _tabView(int indice) {
    return switch (indice) {
      0 => _buildInicioTab(),
      1 => _buildAgendaTab(),
      2 => const PsychologistAlertsScreen(embedded: true),
      _ => PsychologistProfileScreen(
          onLogout: widget.onLogout,
          embedded: true,
        ),
    };
  }

  Widget _buildInicioTab() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: _BrandMark(),
                ),
                const SizedBox(height: 14),
                _buildProfileHeader(),
                const SizedBox(height: 18),
                _buildSummaryCards(),
                const SizedBox(height: 22),
                _SectionHeading(
                  // El titulo y la etiqueta salian fijos y mentian: decian
                  // 'INMEDIATA' y 'En 30 min' con la agenda vacia. Ahora
                  // dependen de si hay una cita pendiente de verdad.
                  title: _cargando
                      ? 'PRÓXIMA CONSULTA'
                      : (_proximaCita != null
                          ? 'PRÓXIMA CONSULTA INMEDIATA'
                          : 'SIN CONSULTAS PROGRAMADAS'),
                  trailing: _proximaCita == null
                      ? null
                      : _Tag(
                          label: _etiquetaCuentaAtras(_proximaCita!),
                          foreground: PortalColors.forest,
                          background: PortalColors.sage,
                        ),
                ),
                const SizedBox(height: 10),
                _buildNextAppointment(),
                const SizedBox(height: 22),
                _SectionHeading(
                  title: 'Alertas Clínicas Recientes',
                  // Decia '1 Activa' siempre, y contradecía el ALERTAS 0 de
                  // arriba cuando no habia ninguna.
                  trailing: _cargando || _alertasAbiertas == 0
                      ? null
                      : _Tag(
                          label: _alertasAbiertas == 1
                              ? '1 Activa'
                              : '$_alertasAbiertas Activas',
                          foreground: PortalColors.alertFg,
                          background: PortalColors.claySoft,
                        ),
                  serif: true,
                ),
                const SizedBox(height: 10),
                _buildRecentAlert(),
                const SizedBox(height: 18),
                _buildAvailabilityCard(),
                const SizedBox(height: 18),
                const _ConfidentialityNotice(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAgendaTab() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionHeading(
                  title: _selectedDayOffset == 0
                      ? 'Agenda de Hoy'
                      : 'Agenda del ${_weekdayNames[(_today.weekday - 1 + _selectedDayOffset) % 7].toLowerCase()}',
                  // El '3 pacientes restantes' estaba fijo en el codigo.
                  // Sale de los datos.
                  trailing: Text(
                    _cargando ? '' : _textoPacientesAgenda,
                    style: const TextStyle(color: PortalColors.inkSoft, fontSize: 13),
                  ),
                  serif: true,
                ),
                const SizedBox(height: 12),
                _buildDateSelector(),
                const SizedBox(height: 14),
                _buildAgenda(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final perfil = _perfil;

    // El encabezado se construye con lo que hay, no con lo que se supone. Sin
    // perfil muestra un marcador, nunca un nombre de relleno.
    final nombre = perfil?.nombre;
    final descripcion = perfil?.descripcion ?? '';
    final iniciales = nombre == null || nombre.isEmpty ? '--' : _iniciales(nombre);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PortalColors.forest, PortalColors.forestDeep],
        ),
        borderRadius: BorderRadius.circular(PortalShape.hero),
        boxShadow: PortalShadows.hero,
      ),
      child: Stack(
        children: [
          // Los anillos decorativos dan profundidad sin tapar informacion.
          const Positioned(
            top: -90,
            right: -70,
            child: _Ring(size: 220, opacity: .10),
          ),
          const Positioned(
            bottom: -80,
            right: 70,
            child: _Ring(size: 150, opacity: .08),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Tooltip(
                      message: 'Mi perfil',
                      child: InkWell(
                        key: const Key('openProfileButton'),
                        onTap: _openProfile,
                        customBorder: const CircleBorder(),
                        child: _Avatar(
                          initials: iniciales,
                          background: PortalColors.cream,
                          size: 58,
                          fotoUrl: perfil?.fotoUrl,
                          borderColor: Colors.white24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            nombre ?? 'Cargando perfil...',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PortalColors.cream,
                              fontSize: 21,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'serif',
                            ),
                          ),
                          if (descripcion.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              descripcion,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: PortalColors.cream.withValues(alpha: .72),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    PopupMenuButton<_ProfileAction>(
                      tooltip: 'Perfil profesional',
                      iconColor: PortalColors.cream,
                      onSelected: (action) {
                        if (action == _ProfileAction.logout) {
                          widget.onLogout?.call();
                        } else {
                          _openProfile();
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: _ProfileAction.profile,
                          child: ListTile(
                            leading: Icon(Icons.person_outline_rounded),
                            title: Text('Mi perfil'),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        PopupMenuItem(
                          value: _ProfileAction.logout,
                          child: ListTile(
                            leading: Icon(Icons.logout_rounded),
                            title: Text('Cerrar sesión'),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          Icons.more_vert_rounded,
                          color: PortalColors.cream,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _HeroAction(
                        key: const Key('openNotificationsButton'),
                        icon: Icons.notifications_none_rounded,
                        label: 'Notificaciones',
                        badge: _alertasAbiertas,
                        onTap: _openNotifications,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HeroAction(
                        key: const Key('refreshAgendaButton'),
                        icon: Icons.sync_rounded,
                        label: 'Actualizar',
                        onTap: _cargar,
                      ),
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


  Widget _buildDateSelector() {
    return Row(
      children: [
        for (var offset = 0; offset < 5; offset++) ...[
          if (offset > 0) const SizedBox(width: 8),
          Expanded(
            child: _DateCard(
              // La clave permite que un test toque "el dia de manana" sin
              // adivinar el nombre del dia de la semana, que cambia segun
              // el reloj.
              key: Key('dia-$offset'),
              date: _today.add(Duration(days: offset)),
              dayLabel: _weekdayNames[(_today.weekday - 1 + offset) % 7],
              selected: offset == _selectedDayOffset,
              onTap: () => setState(() => _selectedDayOffset = offset),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryCards() {
    final citasHoy = _citas.where((c) => c.estado.ocupaSlot).length;
    final alertasAbiertas = _alertas.where((a) => a.abierta).length;
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            key: const Key('summaryCitas'),
            icon: Icons.calendar_month_outlined,
            label: 'CITAS',
            value: _cargando ? '--' : '$citasHoy',
            subtitle: 'Próximos días',
            color: PortalColors.forest,
            background: PortalColors.sage,
            onTap: _irAAgenda,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryCard(
            key: const Key('summaryAlertas'),
            icon: Icons.warning_amber_rounded,
            label: 'ALERTAS',
            value: _cargando ? '--' : '$alertasAbiertas',
            subtitle: 'Por revisar',
            color: PortalColors.alertFg,
            background: PortalColors.claySoft,
            onTap: _openAlerts,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryCard(
            key: const Key('summaryTests'),
            icon: Icons.task_alt_rounded,
            label: 'TESTS',
            value: '5',
            subtitle: 'Instrumentos',
            color: PortalColors.ink,
            background: PortalColors.sand,
            onTap: _openTestsInfo,
          ),
        ),
      ],
    );
  }

  /// Cita que se muestra destacada: la proxima que sigue disponible.
  Cita? get _proximaCita {
    final hoy = DateTime.now();
    final candidatas = _citas
        .where((c) => c.estado.ocupaSlot && !c.fechaHora.isBefore(hoy))
        .toList()
      ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return candidatas.isEmpty ? null : candidatas.first;
  }

  Widget _buildNextAppointment() {
    if (_cargando) {
      return const _AgendaEstado(mensaje: 'Cargando proxima consulta...');
    }

    final cita = _proximaCita;
    if (cita == null) {
      return _SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Row(
          children: [
            const Icon(
              Icons.event_busy_outlined,
              color: PortalColors.inkSoft,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _error != null
                    ? 'No se pudo consultar la agenda.'
                    : 'No tienes consultas pendientes.',
                style: const TextStyle(
                  color: PortalColors.inkSoft,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final nombre = cita.nombrePaciente ?? 'Paciente';
    final hora = _hora(cita.fechaHora);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(PortalShape.card),
        boxShadow: PortalShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // La hora como sello: es lo primero que busca el profesional.
              Container(
                width: 74,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: PortalColors.forest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      hora,
                      style: const TextStyle(
                        color: PortalColors.cream,
                        fontSize: 18,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'serif',
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'HRS',
                      style: TextStyle(
                        color: PortalColors.cream.withValues(alpha: .65),
                        fontSize: 9,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: PortalColors.ink,
                        fontSize: 19,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'serif',
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Wrap y no Row: en pantallas angostas el motivo y la
                    // modalidad no caben en una linea.
                    Wrap(
                      spacing: 7,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          cita.motivoConsulta ?? 'Consulta',
                          style: const TextStyle(
                            color: PortalColors.inkSoft,
                            fontSize: 12.5,
                          ),
                        ),
                        const _Dot(),
                        Text(
                          cita.modalidad.etiqueta,
                          style: const TextStyle(
                            color: PortalColors.forest,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            key: const Key('quickRecordButton'),
            onPressed: () => _openFicha(cita),
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('Ficha Rápida'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }


  /// Citas que caen en el dia que esta seleccionado en la tira de fechas.
///
/// Antes la tira de fechas no filtraba nada: se tocaba "manana" y salia la
/// misma lista de siempre, incluida la cita de hoy. El titulo decia "Agenda
/// de Hoy" mientras la lista mezclaba varios dias.
///
/// La comparacion es por fecha local, no por instante: dos citas del mismo dia
/// son del mismo dia aunque esten a distinta hora.
List<Cita> get _citasDelDiaSeleccionado {
    final dia = DateTime(
      _today.year,
      _today.month,
      _today.day,
    ).add(Duration(days: _selectedDayOffset));

    return _citas
        .where((c) {
          final f = c.fechaHora.toLocal();
          return f.year == dia.year && f.month == dia.month && f.day == dia.day;
        })
        .toList()
      ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
  }

  Widget _buildAgenda() {
    if (_cargando) {
      return const _AgendaEstado(mensaje: 'Cargando agenda...');
    }
    if (_error != null) {
      return _AgendaEstado(
        mensaje: _error!,
        esError: true,
        onReintentar: _cargar,
      );
    }
    final citasDelDia = _citasDelDiaSeleccionado;
    if (_citas.isEmpty) {
      return const _AgendaEstado(mensaje: 'No tienes citas este día.');
    }
    if (citasDelDia.isEmpty) {
      return const _AgendaEstado(mensaje: 'No tienes citas este día.');
    }

    return Column(
      key: const Key('agendaLista'),
      children: [
        for (final cita in citasDelDia) ...[
          _AgendaTile(
            key: ValueKey('cita-${cita.id}'),
            time: _hora(cita.fechaHora),
            initials: _iniciales(cita.nombrePaciente),
            patient: cita.nombrePaciente ?? 'Paciente',
            description: cita.motivoConsulta ?? cita.modalidad.etiqueta,
            tag: _etiquetaAgenda(cita),
            tagColor: cita.estado.ocupaSlot ? PortalColors.forest : PortalColors.inkSoft,
            completed: cita.estado == EstadoCita.completada,
            highlighted:
                cita.estado == EstadoCita.confirmada && cita.esFutura(),
            statusText: _textoEstado(cita),
            statusIcon: _iconoEstado(cita),
            statusColor: cita.estado == EstadoCita.cancelada ? PortalColors.alertFg : PortalColors.forest,
            ocupada: _cambiandoCita == cita.id,
            onConfirmar: cita.estado == EstadoCita.pendiente
                ? () => _cambiarEstadoCita(cita, EstadoCita.confirmada)
                : null,
            onCompletar: cita.estado == EstadoCita.confirmada
                ? () => _cambiarEstadoCita(cita, EstadoCita.completada)
                : null,
            onCancelar: cita.estado.ocupaSlot
                ? () => _cambiarEstadoCita(cita, EstadoCita.cancelada)
                : null,
            onVerFicha: cita.estado == EstadoCita.completada
                ? () => _openFicha(cita)
                : null,
            onUnirse: cita.modalidad != TipoModalidad.presencial &&
                    cita.estado.ocupaSlot
                ? () => _abrirVideollamada(cita)
                : null,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  /// Texto de estado que aparece bajo la cita.
  String _textoEstado(Cita cita) => switch (cita.estado) {
        // Todavia no existe la ficha clinica (RF11): no se puede afirmar que
        // haya notas guardadas.
        EstadoCita.completada => 'Realizada',
        EstadoCita.cancelada => 'Cita cancelada',
        EstadoCita.confirmada =>
          '${cita.modalidad.etiqueta} · Listo para iniciar',
        EstadoCita.pendiente => cita.modalidad.etiqueta,
      };

  /// Icono del estado. Se distinguen confirmada de pendiente a simple vista.
  IconData _iconoEstado(Cita cita) => switch (cita.estado) {
        EstadoCita.completada => Icons.check_rounded,
        EstadoCita.cancelada => Icons.close_rounded,
        EstadoCita.confirmada => Icons.radio_button_checked_rounded,
        EstadoCita.pendiente => Icons.hourglass_bottom_rounded,
      };

  /// Pacientes distintos que aparecen en la agenda del dia.
  ///
  /// Cuenta personas, no citas: un paciente con tres citas es uno. Y el
  /// singular se resuelve aqui para que no queden '1 paciente' y
  /// '3 paciente' pululando por ahi.
  int get _pacientesEnAgenda =>
      _citas.map((c) => c.idPaciente).toSet().length;

  String get _textoPacientesAgenda {
    final n = _pacientesEnAgenda;
    if (n == 0) return 'Sin pacientes';
    return n == 1 ? '1 paciente' : '$n pacientes';
  }

  int get _alertasAbiertas => _alertas.where((a) => a.abierta).length;

  /// Cuanto falta para una cita, en palabras.
  ///
  /// Antes decia 'En 30 min' fijo, con o sin cita. Si la cita ya paso, no se
  /// muestra el conde atras, porque un '-15 min' en la pantalla de una
  /// consulta pendiente confunde.
  String _etiquetaCuentaAtras(Cita cita) {
    final minutos = cita.fechaHora.difference(DateTime.now()).inMinutes;
    if (minutos <= 0) {
      final ya = cita.fechaHora;
      return 'Hoy ${_hora(ya)}';
    }
    if (minutos < 60) return 'En $minutos min';

    final horas = (minutos / 60).floor();
    if (horas < 24) return 'En $horas h';

    final dias = (minutos / 1440).floor();
    return dias == 1 ? 'Mañana' : 'En $dias días';
  }

  /// `HH:MM` en hora local. La base entrega UTC; sin convertir, una cita de
  /// las 15:00 UTC se veria a las 15:00 aunque sean las 10:00 del usuario.
  String _hora(DateTime momento) =>
      '${momento.hour.toString().padLeft(2, '0')}:'
      '${momento.minute.toString().padLeft(2, '0')}';

  /// Primeras iniciales del nombre. Si no hay nombre, un guion.
  String _iniciales(String? nombre) => iniciales(nombre);

  /// Texto de la etiqueta segun el estado. `COMPLETADA` se muestra como
  /// "Realizada" porque es el termino que usa el resto de la app.
  String _etiquetaAgenda(Cita cita) {
    return switch (cita.estado) {
      EstadoCita.completada => 'Realizada',
      EstadoCita.confirmada => 'Confirmada',
      EstadoCita.cancelada => 'Cancelada',
      EstadoCita.pendiente => 'Por confirmar',
    };
  }

  /// Alerta mas grave y reciente que sigue abierta.
  Alerta? get _alertaPrincipal {
    if (_alertas.isEmpty) return null;
    final ordenadas = List<Alerta>.of(_alertas)
      ..sort((a, b) {
        final porGravedad = b.severidad.indice.compareTo(a.severidad.indice);
        if (porGravedad != 0) return porGravedad;
        return b.fechaAlerta.compareTo(a.fechaAlerta);
      });
    return ordenadas.first;
  }

  Widget _buildRecentAlert() {
    if (_cargando) {
      return const _AgendaEstado(mensaje: 'Cargando alertas...');
    }

    final alerta = _alertaPrincipal;
    if (alerta == null) {
      return const _SurfaceCard(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Row(
          children: [
            Icon(Icons.verified_outlined, color: PortalColors.forest, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Sin alertas abiertas.',
                style: TextStyle(
                  color: PortalColors.inkSoft,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final nombre = alerta.nombrePaciente ?? 'Paciente';
    final horas = DateTime.now().difference(alerta.fechaAlerta).inHours;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PortalColors.claySoft,
        borderRadius: BorderRadius.circular(PortalShape.card),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: PortalColors.alertFg,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: const TextStyle(
                        color: PortalColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      horas <= 1 ? 'Hace menos de una hora' : 'Hace $horas horas',
                      style: const TextStyle(
                        color: PortalColors.inkSoft,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: PortalColors.alertFg,
                  borderRadius: BorderRadius.circular(PortalShape.chip),
                ),
                child: Text(
                  alerta.severidad.etiqueta,
                  style: const TextStyle(
                    color: PortalColors.cream,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              alerta.motivoClaro,
              style: const TextStyle(
                color: PortalColors.inkSoft,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('openAlertRecordButton'),
                  onPressed: () {
                    final cita = _citaDePaciente(alerta.idPaciente);
                    if (cita == null) {
                      _showNotice(
                        'Ese paciente no tiene citas en tu agenda, así que no hay ficha que abrir.',
                      );
                      return;
                    }
                    _openFicha(cita);
                  },
                  icon: const Icon(Icons.description_outlined, size: 16),
                  label: const Text('Ver ficha'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PortalColors.forest,
                    side: BorderSide(
                      color: PortalColors.forest.withValues(alpha: .3),
                    ),
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('openAlertsDashboardButton'),
                  onPressed: _openAlerts,
                  icon: const Icon(Icons.analytics_outlined, size: 16),
                  label: const Text('Ver analisis de riesgo'),
                  style: FilledButton.styleFrom(
                    backgroundColor: PortalColors.alertFg,
                    minimumSize: const Size(0, 44),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildAvailabilityCard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final details = Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: PortalColors.sage,
                border: Border.all(color: PortalColors.line),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(
                Icons.edit_calendar_outlined,
                color: PortalColors.forest,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: _openPracticeSettings,
                borderRadius: BorderRadius.circular(5),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gestión de Turnos',
                        style: TextStyle(
                          color: PortalColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'serif',
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Cambia tus horarios de atención',
                        style: TextStyle(color: PortalColors.inkSoft, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        return _SurfaceCard(
          padding: const EdgeInsets.all(14),
          child: details,
        );
      },
    );
  }
}

enum _ProfileAction { profile, logout }

/// Estado de la agenda: cargando, vacio, error.
///
/// Existe porque una pantalla clinica no puede quedar en blanco si la red
/// falla: el profesional tiene que saber si no tiene citas o si la pantalla
/// esta rota. Son dos cosas distintas y no se pueden mostrar igual.
class _AgendaEstado extends StatelessWidget {
  const _AgendaEstado({
    required this.mensaje,
    this.esError = false,
    this.onReintentar,
  });

  final String mensaje;
  final bool esError;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Row(
        children: [
          Icon(
            esError ? Icons.cloud_off_outlined : Icons.event_available_outlined,
            color: esError ? PortalColors.alertFg : PortalColors.inkSoft,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensaje,
              style: const TextStyle(color: PortalColors.inkSoft, fontSize: 14, height: 1.4),
            ),
          ),
          if (onReintentar != null)
            TextButton(
              onPressed: onReintentar,
              child: const Text('Reintentar'),
            ),
        ],
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(PortalShape.card),
        boxShadow: PortalShadows.card,
      ),
      child: child,
    );
  }
}


class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.initials,
    required this.background,
    this.size = 44,
    this.fotoUrl,
    this.borderColor = PortalColors.line,
  });

  final String initials;
  final Color background;
  final double size;

  /// Foto de perfil. Si falta o no carga, se muestran las iniciales.
  final String? fotoUrl;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final url = fotoUrl;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: borderColor, width: 1.5),
        shape: BoxShape.circle,
      ),
      child: url == null
          ? _iniciales()
          : ClipOval(
              child: Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => _iniciales(),
              ),
            ),
    );
  }

  Widget _iniciales() {
    return Text(
      initials,
      style: TextStyle(
        color: PortalColors.forest,
        fontSize: size * .27,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}


class _DateCard extends StatelessWidget {
  const _DateCard({
    super.key,
    required this.date,
    required this.dayLabel,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final String dayLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground =
        selected ? PortalColors.cream.withValues(alpha: .8) : PortalColors.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: '$dayLabel ${date.day}',
      child: InkWell(
        key: Key('day-${date.day}'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 72,
          padding: EdgeInsets.zero,
          decoration: BoxDecoration(
            color: selected ? PortalColors.forest : PortalColors.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected ? PortalShadows.card : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayLabel,
                style: TextStyle(
                  fontSize: 10,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .6,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 19,
                  height: 1,
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                  color: selected ? PortalColors.cream : PortalColors.ink,
                ),
              ),
              const SizedBox(height: 3),
              if (selected)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: PortalColors.cream.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(PortalShape.chip),
                  ),
                  child: const Text(
                    'HOY',
                    style: TextStyle(
                      color: PortalColors.cream,
                      fontSize: 8,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .5,
                    ),
                  ),
                )
              else
                const Icon(Icons.circle, size: 4, color: PortalColors.line),
            ],
          ),
        ),
      ),
    );
  }
}


class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.background,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final contenido = Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 15),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
              if (onTap != null) ...[
                const Spacer(),
                Icon(
                  Icons.north_east_rounded,
                  size: 13,
                  color: color.withValues(alpha: .55),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: PortalColors.ink,
              fontSize: 27,
              height: 1,
              fontWeight: FontWeight.w700,
              fontFamily: 'serif',
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: PortalColors.inkSoft,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return contenido;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: contenido,
      ),
    );
  }
}


class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    this.trailing,
    this.serif = false,
  });

  final String title;
  final Widget? trailing;
  final bool serif;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (!serif) ...[
          Container(
            width: 16,
            height: 3,
            decoration: BoxDecoration(
              color: PortalColors.clay,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: serif ? PortalColors.ink : PortalColors.inkSoft,
              fontSize: serif ? 20 : 12.5,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: serif ? 0 : .9,
              fontFamily: serif ? 'serif' : null,
            ),
          ),
        ),
        trailing ?? const SizedBox.shrink(),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(PortalShape.chip),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.circle, size: 4, color: PortalColors.inkSoft);
  }
}


class _AgendaTile extends StatelessWidget {
  const _AgendaTile({
    super.key,
    required this.time,
    required this.initials,
    required this.patient,
    required this.description,
    required this.tag,
    required this.tagColor,
    this.highlighted = false,
    this.completed = false,
    this.statusText,
    this.statusColor,
    this.statusIcon,
    this.ocupada = false,
    this.onConfirmar,
    this.onCompletar,
    this.onCancelar,
    this.onVerFicha,
    this.onUnirse,
  });

  final String time;
  final String initials;
  final String patient;
  final String description;
  final String tag;
  final Color tagColor;
  final bool highlighted;
  final bool completed;
  final String? statusText;
  final Color? statusColor;
  final IconData? statusIcon;

  /// `true` mientras se guarda el estado de esta cita: deshabilita acciones.
  final bool ocupada;
  final VoidCallback? onConfirmar;
  final VoidCallback? onCompletar;
  final VoidCallback? onCancelar;
  final VoidCallback? onVerFicha;
  final VoidCallback? onUnirse;

  bool get _tieneAcciones =>
      onConfirmar != null ||
      onCompletar != null ||
      onCancelar != null ||
      onVerFicha != null ||
      onUnirse != null;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 480;
    return _SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        children: [
          if (narrow)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        time,
                        style: const TextStyle(
                          color: PortalColors.forest,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _Avatar(
                      initials: initials,
                      background: highlighted
                          ? PortalColors.sage
                          : PortalColors.sageSoft,
                      size: 38,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _patientDetails()),
                  ],
                ),
                const SizedBox(height: 7),
                Align(
                  alignment: Alignment.centerRight,
                  child: _appointmentTag(),
                ),
              ],
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 58,
                  child: Text(
                    time,
                    style: const TextStyle(
                      color: PortalColors.forest,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _Avatar(
                  initials: initials,
                  background: highlighted
                      ? PortalColors.sage
                      : PortalColors.sageSoft,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(child: _patientDetails()),
                const SizedBox(width: 5),
                _appointmentTag(),
              ],
            ),
          if (statusText case final statusText?) ...[
            const Divider(height: 18, color: PortalColors.line),
            Row(
              children: [
                Icon(
                  statusIcon ??
                      (completed
                          ? Icons.check_rounded
                          : Icons.hourglass_bottom_rounded),
                  color: statusColor ?? PortalColors.forest,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor ?? PortalColors.forest,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_tieneAcciones) ...[
            const Divider(height: 18, color: PortalColors.line),
            _acciones(),
          ],
        ],
      ),
    );
  }

  Widget _patientDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          patient,
          style: const TextStyle(
            color: PortalColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 3),
        Text(description, style: const TextStyle(color: PortalColors.inkSoft, fontSize: 12)),
      ],
    );
  }

  Widget _appointmentTag() {
    return _Tag(
      label: tag,
      foreground: tagColor,
      background: tagColor == PortalColors.forest ? PortalColors.sage : PortalColors.sand,
    );
  }

  /// Accion principal segun el estado, mas cancelar en el menu de desborde.
  Widget _acciones() {
    final estilo = OutlinedButton.styleFrom(
      foregroundColor: PortalColors.forest,
      side: BorderSide(color: PortalColors.forest.withValues(alpha: .5)),
      visualDensity: VisualDensity.compact,
    );

    final principal = onConfirmar != null
        ? OutlinedButton.icon(
            onPressed: ocupada ? null : onConfirmar,
            icon: const Icon(Icons.check_rounded, size: 15),
            label: const Text('Confirmar'),
            style: estilo,
          )
        : onCompletar != null
            ? OutlinedButton.icon(
                onPressed: ocupada ? null : onCompletar,
                icon: const Icon(Icons.task_alt_rounded, size: 15),
                label: const Text('Completar'),
                style: estilo,
              )
            : onVerFicha != null
                ? OutlinedButton.icon(
                    onPressed: onVerFicha,
                    icon: const Icon(Icons.description_outlined, size: 15),
                    label: const Text('Ver ficha'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PortalColors.forest,
                      side: const BorderSide(color: PortalColors.line),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                : null;

    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        if (ocupada)
          const Padding(
            padding: EdgeInsets.only(right: 2),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        if (onUnirse != null)
          OutlinedButton.icon(
            onPressed: onUnirse,
            icon: const Icon(Icons.videocam_rounded, size: 15),
            label: const Text('Unirse'),
            style: estilo,
          ),
        ?principal,
        if (onCancelar != null)
          PopupMenuButton<String>(
            enabled: !ocupada,
            tooltip: 'Más acciones',
            onSelected: (_) => onCancelar!(),
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
                value: 'cancelar',
                child: Text('Cancelar cita'),
              ),
            ],
            icon: const Icon(Icons.more_horiz_rounded, color: PortalColors.forest, size: 20),
          ),
      ],
    );
  }
}

class _ConfidentialityNotice extends StatelessWidget {
  const _ConfidentialityNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('confidentialityNotice'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PortalColors.sand,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: PortalColors.forest,
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Aviso de Confidencialidad Sanitaria',
                  style: TextStyle(
                    color: PortalColors.forest,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            'Los datos clínicos de tus pacientes son privados. Solo tú puedes verlos y cada vez que abres una ficha queda registrado, como exige la ley de protección de datos en salud.',
            style: TextStyle(
              color: PortalColors.inkSoft,
              fontSize: 12,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}



/// Barra inferior del portal: flota sobre el fondo calido y marca el destino
/// activo con una pastilla verde. Se queda dentro de esta pantalla porque el
/// resto de la app conserva la barra del contrato.
class _PortalNav extends StatelessWidget {
  const _PortalNav({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const List<
      ({Key key, IconData icon, IconData activeIcon, String label})> _destinos = [
    (
      key: Key('navInicio'),
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Inicio',
    ),
    (
      key: Key('navAgenda'),
      icon: Icons.calendar_month_outlined,
      activeIcon: Icons.calendar_month_rounded,
      label: 'Agenda',
    ),
    (
      key: Key('navAlertas'),
      icon: Icons.warning_amber_outlined,
      activeIcon: Icons.warning_amber_rounded,
      label: 'Alertas',
    ),
    (
      key: Key('navPerfil'),
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Perfil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: PortalColors.surface,
          borderRadius: BorderRadius.circular(26),
          boxShadow: PortalShadows.nav,
        ),
        child: Row(
          children: [
            for (var i = 0; i < _destinos.length; i++)
              Expanded(child: _destino(i, _destinos[i])),
          ],
        ),
      ),
    );
  }

  Widget _destino(
    int indice,
    ({Key key, IconData icon, IconData activeIcon, String label}) item,
  ) {
    final activo = indice == selectedIndex;
    final color = activo ? PortalColors.forest : PortalColors.inkSoft;
    return Semantics(
      button: true,
      selected: activo,
      label: item.label,
      child: Material(
        color: activo ? PortalColors.sage : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          key: item.key,
          onTap: () => onDestinationSelected(indice),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(activo ? item.activeIcon : item.icon, size: 21, color: color),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    height: 1,
                    fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Boton translucido sobre el encabezado verde.
class _HeroAction extends StatelessWidget {
  const _HeroAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final alertas = badge ?? 0;
    return Material(
      color: Colors.white.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 17, color: PortalColors.cream),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PortalColors.cream,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (alertas > 0)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: PortalColors.cream,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$alertas',
                    style: const TextStyle(
                      color: PortalColors.forest,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anillo decorativo del encabezado. No recibe toques.
class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: opacity),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Marca sin nombre, para el encabezado en pantallas anchas.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: PortalColors.cream.withValues(alpha: .55),
          width: 1.5,
        ),
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/logo_mindjora_marca.jpg',
          width: 35,
          height: 35,
          fit: BoxFit.cover,
          semanticLabel: 'Mindjora',
        ),
      ),
    );
  }
}
