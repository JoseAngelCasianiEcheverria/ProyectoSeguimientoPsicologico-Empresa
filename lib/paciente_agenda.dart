import 'package:flutter/material.dart';

import 'design_system.dart';
import 'paciente_detalle_sesion.dart';
import 'paciente_diario.dart';
import 'paciente_inicio.dart';
import 'paciente_notificaciones.dart';
import 'paciente_perfil.dart';
import 'widgets.dart';

/// La captura es maqueta: lo que todavía no tiene flujo conserva el aspecto.
void _noop() {}

/// Vista: especialistas verificados del paciente.
///
/// Directorio con buscador, modalidad, especialidad, fecha y hora. El buscador
/// filtra de verdad (por nombre, motivo o enfoque) y las horas se pueden elegir;
/// la modalidad y la especialidad mueven su selección. Los horarios de cada
/// tarjeta son los de la captura («hoy», «mañana»), así que cambiar la fecha no
/// reescribe el contenido de las tarjetas: el inventario real por día todavía
/// no existe. El botón de filtros y el convenio son solo aspecto; la campana
/// abre las notificaciones.
/// «Reservar Cita» abre el detalle de la sesión con la hora elegida; si no hay
/// hora elegida, avisa en vez de abrirlo.
class PacienteAgendaPage extends StatefulWidget {
  const PacienteAgendaPage({super.key, this.initialDateIndex = 1});

  /// MAR 25: el día que llega seleccionado en el diseño.
  final int initialDateIndex;

  @override
  State<PacienteAgendaPage> createState() => _PacienteAgendaPageState();
}

class _PacienteAgendaPageState extends State<PacienteAgendaPage> {
  final TextEditingController _query = TextEditingController();

  /// «Online (Videollamada)», con lo que abre la vista.
  int _modality = 0;

  /// «Ansiedad y Estrés», la especialidad marcada en el diseño.
  int _specialty = 1;

  late int _date = widget.initialDateIndex;

  /// Hora elegida por tarjeta, indexada por [_Specialist.id].
  final Map<String, String> _slots = <String, String>{};

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Tarjetas que casan con la búsqueda.
  List<_Specialist> get _results {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return _kSpecialists;
    return _kSpecialists.where((s) => s.haystack.contains(q)).toList();
  }

  void _pickSlot(_Specialist specialist, String slot) {
    setState(() {
      if (_slots[specialist.id] == slot) {
        _slots.remove(specialist.id);
      } else {
        _slots[specialist.id] = slot;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopBar(),
                    const SizedBox(height: 22),
                    _buildEyebrow(),
                    const SizedBox(height: 14),
                    _buildTitleBlock(),
                    const SizedBox(height: 16),
                    _buildSearch(),
                    const SizedBox(height: 12),
                    _buildModality(),
                    const SizedBox(height: 12),
                    _buildSpecialties(),
                    const SizedBox(height: 22),
                    _buildDates(),
                    const SizedBox(height: 14),
                    ..._buildResults(results),
                  ],
                ),
              ),
            ),
            PanelBottomNav(
              selectedIndex: 1,
              backgroundColor: Colors.white,
              borderColor: AppColors.border,
              selectedColor: AppColors.brand,
              idleColor: AppColors.textFaint,
              onTabSelected: _openTab,
            ),
          ],
        ),
      ),
    );
  }

  // --- Cabecera ----------------------------------------------------------

  Widget _buildTopBar() {
    return Row(
      children: [
        const BrandLogo(size: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'MINDJORA',
                style: TextStyle(
                  color: AppColors.brand,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                'Especialistas',
                style: AppText.wordmark.copyWith(
                  color: AppColors.ink,
                  fontSize: 17,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
        SquareIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notificaciones',
          onPressed: _openNotifications,
          badge: true,
          badgeColor: AppColors.dayActive,
        ),
        const SizedBox(width: 9),
        const SquareIconButton(
          icon: Icons.person_outline_rounded,
          tooltip: 'Mi perfil',
          onPressed: _noop,
        ),
      ],
    );
  }

  /// «CUIDADO CLÍNICO» con el contador de disponibles a la derecha.
  ///
  /// Solo el contador es `Flexible`: con dos hijos flexibles Flutter les parte
  /// el espacio a mitades y la píldora se recorta. Así el rótulo se queda con
  /// su ancho natural y la píldora cede si no cabe.
  Widget _buildEyebrow() {
    return Row(
      children: [
        const Text(
          'CUIDADO CLÍNICO',
          style: TextStyle(
            color: AppColors.brand,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(child: _availabilityPill()),
      ],
    );
  }

  /// Contador de especialistas del encabezado.
  Widget _availabilityPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.dayActive,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          const Flexible(
            child: Text(
              '24 especialistas disponibles',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Especialistas verificados',
          style: AppText.display.copyWith(color: AppColors.ink, fontSize: 26),
        ),
        const SizedBox(height: 8),
        Text(
          'Encuentra un espacio seguro guiado por profesionales con '
          'experiencia clínica certificada.',
          style: AppText.body.copyWith(
            color: AppColors.inkSoft,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  // --- Buscador, modalidad y especialidad --------------------------------

  Widget _buildSearch() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 19, color: AppColors.inkSoft),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: AppColors.ink, fontSize: 13.5),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'Buscar por nombre, motivo o enfoque...',
                hintStyle: TextStyle(color: AppColors.textFaint, fontSize: 13.5),
              ),
            ),
          ),
          const InkWell(
            onTap: _noop,
            child: Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.tune_rounded, size: 19, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModality() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _kModalities.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _ModalitySegment(
                modality: _kModalities[i],
                selected: _modality == i,
                onTap: () => setState(() => _modality = i),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecialties() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < _kSpecialties.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _SpecialtyChip(
              label: _kSpecialties[i],
              selected: _specialty == i,
              onTap: () => setState(() => _specialty = i),
            ),
          ],
        ],
      ),
    );
  }

  // --- Tira de fechas ----------------------------------------------------

  Widget _buildDates() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelSectionHeading(
          title: 'Seleccionar fecha preferida',
          color: AppColors.ink,
          trailing: Text(
            'Septiembre 2026',
            style: TextStyle(color: AppColors.inkSoft, fontSize: 12.5),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (var i = 0; i < _kDays.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _DayCard(
                  day: _kDays[i],
                  selected: i == _date,
                  onTap: () => setState(() => _date = i),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // --- Tarjetas ----------------------------------------------------------

  List<Widget> _buildResults(List<_Specialist> specialists) {
    if (specialists.isEmpty) {
      return [
        _EmptyState(query: _query.text, onReset: _clearQuery),
        const SizedBox(height: 12),
      ];
    }
    return [
      for (var i = 0; i < specialists.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        _SpecialistCard(
          specialist: specialists[i],
          selectedSlot: _slots[specialists[i].id],
          onSlotSelected: (slot) => _pickSlot(specialists[i], slot),
          onReserve: () => _reserve(specialists[i]),
        ),
      ],
    ];
  }

  /// La campana de la cabecera abre el centro de notificaciones.
  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PacienteNotificacionesPage(),
      ),
    );
  }

  /// Abre «Detalle de Sesión» con la hora elegida en la tarjeta. Sin hora no
  /// hay nada que reservar: se avisa en vez de abrirlo.
  void _reserve(_Specialist specialist) {
    final slot = _slots[specialist.id];
    if (slot == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Elige una hora para reservar tu cita.')),
        );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PacienteDetalleSesionPage(
          reserva: SesionReserva(
            specialistName: specialist.name,
            initials: specialist.initials,
            role: specialist.role,
            rating: specialist.rating,
            reviews: specialist.reviews,
            focus: specialist.tags.first,
            dateLabel: specialist.sessionDate,
            startTime: slot,
          ),
        ),
      ),
    );
  }

  void _clearQuery() {
    _query.clear();
    setState(() {});
  }

  /// «Inicio» devuelve al panel del paciente. «Agenda» es esta misma pantalla y
  /// «Diario» y «Perfil» sustituyen esta pantalla en vez de apilarse sobre ella.
  /// Tocar la propia pestaña «Agenda» no hace nada: el toque va, pero la vista
  /// no cambia.
  ///
  /// Se deshace **un** empuje, no todos: volver con `popUntil(isFirst)`
  /// acabaría en el login, que es la primera ruta cuando se entra desde ahí.
  void _openTab(int index) {
    if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const PacienteDiarioPage()),
      );
      return;
    }
    if (index == 3) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const PacientePerfilPage()),
      );
      return;
    }
    if (index != 0) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const PacienteInicioPage()),
    );
  }
}

// --- Datos de muestra ------------------------------------------------------

/// Modalidades de la atención.
const _kModalities = <({String label, IconData icon})>[
  (label: 'Online (Videollamada)', icon: Icons.videocam_outlined),
  (label: 'Presencial', icon: Icons.place_outlined),
];

/// Especialidades del filtro horizontal.
const _kSpecialties = <String>[
  'Todos',
  'Ansiedad y Estrés',
  'TCC',
  'Autoestima',
  'Depresión',
];

/// Un día de la tira de fechas. [hasSlots] dibuja el punto de disponibilidad.
class _DayOption {
  const _DayOption(this.weekday, this.day, {this.hasSlots = false});

  final String weekday;
  final String day;
  final bool hasSlots;
}

/// Fechas de septiembre de 2026 que muestra la captura.
const _kDays = <_DayOption>[
  _DayOption('LUN', '24', hasSlots: true),
  _DayOption('MAR', '25', hasSlots: true),
  _DayOption('MIÉ', '26', hasSlots: true),
  _DayOption('JUE', '27'),
  _DayOption('VIE', '28'),
  _DayOption('SÁB', '29'),
];

/// Una tarjeta del directorio.
class _Specialist {
  const _Specialist({
    required this.id,
    required this.name,
    required this.initials,
    required this.role,
    required this.experience,
    required this.rating,
    required this.reviews,
    required this.approach,
    required this.approachIcon,
    required this.tags,
    required this.extraTags,
    required this.sessionDate,
    required this.slotsTitle,
    required this.slotsNote,
    required this.slotsIcon,
    required this.slots,
    required this.price,
    required this.approx,
  });

  /// Identificador estable: la hora elegida se guarda por [id], no por posición.
  final String id;
  final String name;
  final String initials;
  final String role;
  final String experience;
  final String rating;
  final String reviews;

  /// Distintivo bajo el nombre: convenio o enfoque.
  final String approach;
  final IconData approachIcon;

  /// Etiquetas visibles; [extraTags] son las que van plegadas tras «+N más».
  final List<String> tags;
  final int extraTags;

  /// «Disponibilidad hoy (Mar 25):» y su nota de la derecha.
  final String slotsTitle;
  final String slotsNote;

  /// Día de la sesión tal como se lee en «Detalle de Sesión».
  final String sessionDate;
  final IconData slotsIcon;
  final List<String> slots;

  /// «$40 Mil COP» y el aproximado que va debajo.
  final String price;
  final String approx;

  /// Texto por el que busca el buscador: nombre, rol, enfoque y etiquetas.
  String get haystack =>
      '$name $role $approach ${tags.join(' ')}'.toLowerCase();
}

/// Las dos tarjetas de la captura de diseño.
const _kSpecialists = <_Specialist>[
  _Specialist(
    id: 'yani-casiani',
    name: 'Dra. Yani Casiani',
    initials: 'YC',
    role: 'Psicóloga Clínica Sanitaria',
    experience: '8 años exp.',
    rating: '4.9',
    reviews: '128',
    approach: 'Convenio Empresa Disponible',
    approachIcon: Icons.apartment_rounded,
    tags: <String>['TCC', 'Mindfulness', 'Ansiedad'],
    extraTags: 2,
    sessionDate: 'Martes 25 de Octubre',
    slotsTitle: 'Disponibilidad hoy (Mar 25):',
    slotsNote: 'Zona horaria local',
    slotsIcon: Icons.schedule_rounded,
    slots: <String>['16:00', '18:30', '20:00'],
    price: '\$40 Mil COP',
    approx: '\$45.000 COP aprox.',
  ),
  _Specialist(
    id: 'oscar-flerez',
    name: 'Lic. Oscar Flerez',
    initials: 'OF',
    role: 'Psicoterapeuta Integrativo',
    experience: '6 años exp.',
    rating: '4.8',
    reviews: '94',
    approach: 'Enfoque Contextual y ACT',
    approachIcon: Icons.lightbulb_outline_rounded,
    tags: <String>['Humanista', 'Terapia de Aceptación', 'Depresión'],
    extraTags: 0,
    sessionDate: 'Miércoles 26 de Octubre',
    slotsTitle: 'Disponibilidad mañana (Mié 26):',
    slotsNote: 'Sesión 50 min',
    slotsIcon: Icons.calendar_today_rounded,
    slots: <String>['10:00', '15:30'],
    price: '\$30 Mil COP',
    approx: '\$42.000 COP aprox.',
  ),
];

// --- Piezas de la pantalla -------------------------------------------------

/// Media banda de modalidad: la elegida va en blanco sobre la gris.
class _ModalitySegment extends StatelessWidget {
  const _ModalitySegment({
    required this.modality,
    required this.selected,
    required this.onTap,
  });

  final ({String label, IconData icon}) modality;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.soft),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.soft),
            border: Border.all(
              color: selected ? AppColors.border : Colors.transparent,
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x0F000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                modality.icon,
                size: 17,
                color: selected ? AppColors.ink : AppColors.inkSoft,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  modality.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(
                    color: selected ? AppColors.ink : AppColors.inkSoft,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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

/// Chip de especialidad; el elegido va en verde con su marca de verificación.
class _SpecialtyChip extends StatelessWidget {
  const _SpecialtyChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brand : AppColors.chipBg,
      borderRadius: BorderRadius.circular(AppRadius.soft),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.soft),
            border: Border.all(
              color: selected ? AppColors.brand : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppText.body.copyWith(
                  color: selected ? Colors.white : AppColors.ink,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Día de la tira: día de la semana, número y punto si tiene horarios.
class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final _DayOption day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.dayActive : Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.soft),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        child: Container(
          width: 56,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.soft),
            border: Border.all(
              color: selected ? AppColors.dayActive : AppColors.border,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                day.weekday,
                style: AppText.body.copyWith(
                  color: selected ? Colors.white : AppColors.inkSoft,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                day.day,
                style: AppText.body.copyWith(
                  color: selected ? Colors.white : AppColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              // Punto de disponibilidad: hueco reservado aunque no haya
              // horarios, para que los días queden alineados.
              SizedBox(
                height: 5,
                child: day.hasSlots
                    ? Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: selected ? Colors.white : AppColors.dot,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de un especialista: quién es, su distintivo, cuándo y cuánto.
class _SpecialistCard extends StatelessWidget {
  const _SpecialistCard({
    required this.specialist,
    required this.selectedSlot,
    required this.onSlotSelected,
    required this.onReserve,
  });

  final _Specialist specialist;
  final String? selectedSlot;
  final ValueChanged<String> onSlotSelected;
  final VoidCallback onReserve;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const SizedBox(height: 14),
          _buildTags(),
          const SizedBox(height: 14),
          _buildAvailability(),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: AppColors.divider),
          const SizedBox(height: 12),
          _buildPrice(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _VerifiedAvatar(initials: specialist.initials),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      specialist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.wordmark.copyWith(
                        color: AppColors.ink,
                        fontSize: 16,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.star_rounded, size: 15, color: AppColors.star),
                  const SizedBox(width: 3),
                  Text(
                    specialist.rating,
                    style: AppText.body.copyWith(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '(${specialist.reviews})',
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textFaint,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${specialist.role} • ${specialist.experience}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  color: AppColors.inkSoft,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: SoftButton(
                  label: specialist.approach,
                  icon: specialist.approachIcon,
                  onPressed: _noop,
                  backgroundColor: AppColors.softFill,
                  foregroundColor: AppColors.ink,
                  borderColor: AppColors.border,
                  minWidth: 0,
                  minHeight: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTags() {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final tag in specialist.tags) _TagChip(label: tag),
        if (specialist.extraTags > 0)
          _TagChip(label: '+${specialist.extraTags} más', filled: true),
      ],
    );
  }

  /// Bloque gris con el día de los horarios, su nota y las horas elegibles.
  Widget _buildAvailability() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.softFill,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(specialist.slotsIcon, size: 14, color: AppColors.inkSoft),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  specialist.slotsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    color: AppColors.ink,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                specialist.slotsNote,
                style: AppText.body.copyWith(
                  color: AppColors.brand,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              for (var i = 0; i < specialist.slots.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _SlotButton(
                    label: specialist.slots[i],
                    selected: selectedSlot == specialist.slots[i],
                    onTap: () => onSlotSelected(specialist.slots[i]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrice() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    specialist.price,
                    style: AppText.body.copyWith(
                      color: AppColors.ink,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '/ sesión',
                    style: AppText.body.copyWith(
                      color: AppColors.inkSoft,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                specialist.approx,
                style: AppText.bodySmall.copyWith(
                  color: AppColors.textFaint,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 168,
          child: PrimaryButton(
            label: 'Reservar Cita',
            icon: Icons.arrow_forward_rounded,
            onPressed: onReserve,
            minHeight: 46,
          ),
        ),
      ],
    );
  }
}

/// Foto del especialista con el distintivo de verificado.
/// La captura trae fotografías que el proyecto todavía no tiene, así que se
/// resuelven con sus iniciales hasta que lleguen los assets.
class _VerifiedAvatar extends StatelessWidget {
  const _VerifiedAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.chipBg,
              borderRadius: BorderRadius.circular(AppRadius.soft),
              border: Border.all(color: AppColors.border),
            ),
            child: Center(
              child: Text(
                initials,
                style: AppText.wordmark.copyWith(
                  color: AppColors.ink,
                  fontSize: 19,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.brand,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.check_rounded, size: 11, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta de enfoque: «TCC», «Depresión». La última, «+2 más», va rellena.
class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, this.filled = false});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: filled ? AppColors.chipBg : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: AppText.body.copyWith(
          color: AppColors.ink,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Hora elegible; la elegida se pinta en verde de marca.
class _SlotButton extends StatelessWidget {
  const _SlotButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.brandDark : AppColors.ink;
    return SizedBox(
      height: 40,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? AppColors.brandSoft : Colors.white,
          foregroundColor: color,
          side: BorderSide(
            color: selected ? AppColors.brand : AppColors.border,
            width: selected ? 1.4 : 1,
          ),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.soft),
          ),
        ),
        // La tinta va en el `Text` y no solo en `foregroundColor` para que la
        // elección se pueda leer desde fuera, igual que los chips y los días.
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)
              .copyWith(color: color),
        ),
      ),
    );
  }
}

/// Estado sin resultados del buscador.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.query, required this.onReset});

  final String query;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 26, color: AppColors.inkSoft),
          const SizedBox(height: 10),
          Text(
            'Sin especialistas',
            style: AppText.body.copyWith(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            query.trim().isEmpty
                ? 'Ajusta los filtros para ver profesionales.'
                : 'Ningún especialista coincide con «${query.trim()}».',
            textAlign: TextAlign.center,
            style: AppText.bodySmall.copyWith(
              color: AppColors.inkSoft,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          SoftButton(
            label: 'Limpiar búsqueda',
            onPressed: onReset,
            backgroundColor: AppColors.softFill,
            foregroundColor: AppColors.brand,
            borderColor: AppColors.border,
            minWidth: 0,
            minHeight: 38,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            fontSize: 12.5,
          ),
        ],
      ),
    );
  }
}