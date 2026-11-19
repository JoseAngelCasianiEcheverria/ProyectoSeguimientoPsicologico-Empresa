import 'package:flutter/material.dart';

import 'design_system.dart';
import 'widgets.dart';

/// Aviso de confidencialidad del pie, tal como llega en la captura de diseño.
///
/// Es una afirmación legal (secreto profesional), así que, como el resto de
/// textos legales del proyecto, necesita verificación humana antes de
/// publicarse.
const String _kConfidentialityNotice =
    'Confidencialidad de datos psicométricos: uso clínico exclusivo bajo '
    'secreto profesional.';

/// Tiempo que queda para entregar la batería, como en la captura de diseño.
const String _kTimeLeft = 'Faltan 4h 15m';

/// Frase con la que empieza cada pregunta; el ítem se añade después.
const String _kQuestionStem =
    'Durante las últimas 2 semanas, ¿con qué frecuencia te ha molestado ';

/// Opciones de respuesta de PHQ-9 y GAD-7; su posición es la puntuación (0 a 3).
const List<String> _kAnswers = <String>[
  'Para nada',
  'Varios días',
  'Más de la mitad de los días',
  'Casi todos los días',
];

/// Un cuestionario de la batería: sus ítems, las respuestas dadas y por dónde va.
class _Questionnaire {
  _Questionnaire({
    required this.tabLabel,
    required this.name,
    required this.icon,
    required this.items,
    required this.answers,
    this.index = 0,
  });

  /// Texto de la pestaña: «PHQ-9 (Depresión)».
  final String tabLabel;

  /// Nombre corto: «PHQ-9».
  final String name;

  final IconData icon;

  /// Lo que completa la frase «…te ha molestado ___?».
  final List<String> items;

  /// Respuesta elegida por pregunta (0 a 3), o `null` si todavía no hay.
  final List<int?> answers;

  /// Pregunta que se muestra, empezando en 0.
  int index;

  /// Se marca al responder la última pregunta.
  bool done = false;

  int get total => items.length;

  String question(int i) => '$_kQuestionStem${items[i]}?';
}

/// Vista 8: Batería de Tests Pre-consulta.
///
/// Cuestionarios PHQ-9 (depresión) y GAD-7 (ansiedad) que el paciente debe
/// completar antes de su sesión. La pestaña activa, la respuesta elegida, el
/// avance con «Anterior» y «Siguiente» y la fila de la pregunta previa
/// funcionan de verdad. El contador «Faltan 4h 15m» y el botón de ayuda solo
/// conservan el aspecto.
///
/// Arranca como la captura de diseño: PHQ-9, pregunta 3 de 9, con «Varios
/// días» marcado y las dos preguntas anteriores ya respondidas.
///
/// Los enunciados de los ítems son los de los cuestionarios estándar y, como
/// texto clínico, necesitan verificación humana antes de publicarse. El
/// ítem 9 de PHQ-9 pregunta por pensamientos de hacerse daño: cuando exista
/// el servicio, una respuesta distinta de «Para nada» debería avisar a la
/// terapeuta.
class PacienteTestsPage extends StatefulWidget {
  const PacienteTestsPage({super.key});

  @override
  State<PacienteTestsPage> createState() => _PacienteTestsPageState();
}

class _PacienteTestsPageState extends State<PacienteTestsPage> {
  late final List<_Questionnaire> _tests = <_Questionnaire>[
    _Questionnaire(
      tabLabel: 'PHQ-9 (Depresión)',
      name: 'PHQ-9',
      icon: Icons.psychology_outlined,
      items: const <String>[
        'sentirte decaído(a), deprimido(a) o sin esperanzas',
        'tener dificultad para quedarte o permanecer dormido(a), o dormir '
            'demasiado',
        'tener poco interés o placer en hacer las cosas',
        'sentirte cansado(a) o tener poca energía',
        'tener poco apetito o comer en exceso',
        'sentirte mal contigo mismo(a), o sentir que eres un fracaso o que '
            'has quedado mal contigo mismo(a) o con tu familia',
        'tener dificultad para concentrarte, por ejemplo al leer o ver '
            'televisión',
        'moverte o hablar tan despacio que otras personas lo han notado, o '
            'estar tan inquieto(a) que te has movido más de lo habitual',
        'tener pensamientos de que estarías mejor muerto(a) o de hacerte '
            'daño de alguna manera',
      ],
      // Las dos primeras respuestas y la tercera son las de la captura.
      answers: <int?>[1, 1, 1, null, null, null, null, null, null],
      index: 2,
    ),
    _Questionnaire(
      tabLabel: 'GAD-7 (Ansiedad)',
      name: 'GAD-7',
      icon: Icons.air_rounded,
      items: const <String>[
        'sentirte nervioso(a), ansioso(a) o muy alterado(a)',
        'no poder dejar de preocuparte o no poder controlar la preocupación',
        'preocuparte demasiado por diferentes cosas',
        'tener dificultad para relajarte',
        'estar tan inquieto(a) que es difícil permanecer sentado(a)',
        'molestarte o ponerte irritable con facilidad',
        'tener miedo de que algo terrible pueda pasar',
      ],
      answers: <int?>[null, null, null, null, null, null, null],
    ),
  ];

  int _tab = 0;

  /// Si la fila «Pregunta N previa» está desplegada.
  bool _showPrevious = false;

  _Questionnaire get _current => _tests[_tab];

  /// Aviso de que el flujo todavía no existe, en vez de un botón muerto.
  void _pending(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _selectTab(int index) {
    if (index == _tab) return;
    setState(() {
      _tab = index;
      _showPrevious = false;
    });
  }

  void _answer(int value) {
    setState(() {
      _current.answers[_current.index] = value;
      _current.done = false;
    });
  }

  void _previous() {
    final test = _current;
    if (test.index == 0) return;
    setState(() {
      test.index--;
      _showPrevious = false;
    });
  }

  /// Avanza a la siguiente pregunta; en la última cierra el cuestionario y
  /// pasa al que falte, o termina la batería si ya no queda ninguno.
  void _next() {
    final test = _current;
    if (test.answers[test.index] == null) return;

    if (test.index < test.total - 1) {
      setState(() {
        test.index++;
        _showPrevious = false;
      });
      return;
    }

    setState(() => test.done = true);
    final messenger = ScaffoldMessenger.of(context);
    final pending = _tests.indexWhere((t) => !t.done);
    if (pending != -1) {
      setState(() {
        _tab = pending;
        _showPrevious = false;
      });
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${test.name} completado. Continúa con ${_tests[pending].name}.',
            ),
          ),
        );
      return;
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Tests enviados. Tu terapeuta los revisará antes de la sesión.',
          ),
        ),
      );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final test = _current;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildDeadline(),
                    const SizedBox(height: 16),
                    _buildTabs(),
                    const SizedBox(height: 16),
                    _buildProgress(test),
                    const SizedBox(height: 16),
                    _buildQuestion(test),
                    if (test.index > 0) ...[
                      const SizedBox(height: 16),
                      _buildPrevious(test),
                    ],
                    const SizedBox(height: 16),
                    _buildSpecialist(),
                    const SizedBox(height: 16),
                    const PrivacyNotice(
                      text: _kConfidentialityNotice,
                      background: AppColors.softFill,
                      icon: Icons.lock_outline_rounded,
                    ),
                  ],
                ),
              ),
            ),
            _buildActionBar(test),
          ],
        ),
      ),
    );
  }

  // --- Cabecera ----------------------------------------------------------

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const AppBackButton(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'MINDJORA',
                  style: TextStyle(
                    color: AppColors.brand,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  'Batería de Tests',
                  style: AppText.wordmark.copyWith(
                    color: AppColors.ink,
                    fontSize: 18,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          SquareIconButton(
            icon: Icons.help_outline_rounded,
            tooltip: 'Ayuda',
            onPressed: () =>
                _pending('La ayuda de los tests todavía no está disponible.'),
          ),
        ],
      ),
    );
  }

  // --- Límite clínico ------------------------------------------------------

  Widget _buildDeadline() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.soft),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.schedule_rounded,
              size: 17,
              color: AppColors.brand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'LÍMITE CLÍNICO',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    _TimePill(label: _kTimeLeft),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Debe completarse al menos 2 horas antes de tu sesión. El '
                  'resultado será confidencial y analizado previamente por tu '
                  'terapeuta.',
                  style: AppText.bodySmall.copyWith(color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Pestañas -------------------------------------------------------------

  Widget _buildTabs() {
    return Row(
      children: [
        for (var i = 0; i < _tests.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _TestTab(
              label: _tests[i].tabLabel,
              icon: _tests[i].icon,
              selected: i == _tab,
              done: _tests[i].done,
              onTap: () => _selectTab(i),
            ),
          ),
        ],
      ],
    );
  }

  // --- Avance ---------------------------------------------------------------

  Widget _buildProgress(_Questionnaire test) {
    final ratio = (test.index + 1) / test.total;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'CUESTIONARIO ${test.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.brand,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Pregunta ${test.index + 1} de ${test.total}',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Pregunta -------------------------------------------------------------

  Widget _buildQuestion(_Questionnaire test) {
    final selected = test.answers[test.index];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ítem ${test.index + 1}',
            style: const TextStyle(
              color: AppColors.inkSoft,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            test.question(test.index),
            style: AppText.panelHeading.copyWith(
              color: AppColors.ink,
              fontSize: 18,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _kAnswers.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _OptionTile(
              value: i,
              label: _kAnswers[i],
              selected: selected == i,
              onTap: () => _answer(i),
            ),
          ],
        ],
      ),
    );
  }

  /// Fila «Pregunta N previa (Completada)»; desplegada, muestra qué se
  /// preguntó y qué se respondió.
  Widget _buildPrevious(_Questionnaire test) {
    final previousIndex = test.index - 1;
    final answer = test.answers[previousIndex];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: () => setState(() => _showPrevious = !_showPrevious),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: AppColors.brand,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pregunta ${previousIndex + 1} previa (Completada)',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    _showPrevious
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                    color: AppColors.inkSoft,
                  ),
                ],
              ),
            ),
          ),
          if (_showPrevious)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    test.question(previousIndex),
                    style: AppText.bodySmall.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    answer == null
                        ? 'Sin respuesta'
                        : 'Tu respuesta: ${_kAnswers[answer]}',
                    style: const TextStyle(
                      color: AppColors.brandDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // --- Terapeuta ------------------------------------------------------------

  Widget _buildSpecialist() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // La foto de la captura no existe como asset del proyecto: se
          // resuelve con las iniciales, igual que en el panel.
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(AppRadius.soft),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'YC',
              style: AppText.wordmark.copyWith(
                color: AppColors.brandDark,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dra. Yani Casiani',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Psicóloga Clínica asignada',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: AppColors.chipBg,
              borderRadius: BorderRadius.circular(AppRadius.soft),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 15,
              color: AppColors.brand,
            ),
          ),
        ],
      ),
    );
  }

  // --- Barra inferior -------------------------------------------------------

  Widget _buildActionBar(_Questionnaire test) {
    final isLast = test.index == test.total - 1;
    final hasAnswer = test.answers[test.index] != null;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                flex: 1,
                child: SoftButton(
                  label: 'Anterior',
                  icon: Icons.arrow_back_rounded,
                  onPressed: test.index == 0 ? null : _previous,
                  backgroundColor: AppColors.chipBg,
                  foregroundColor: AppColors.ink,
                  borderColor: AppColors.border,
                  minHeight: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: PrimaryButton(
                  label: isLast ? 'Finalizar cuestionario' : 'Siguiente Pregunta',
                  icon: isLast
                      ? Icons.check_rounded
                      : Icons.arrow_forward_rounded,
                  onPressed: hasAnswer ? _next : null,
                  minHeight: 48,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Piezas de la pantalla ------------------------------------------------

/// Píldora blanca con el tiempo que queda: «Faltan 4h 15m».
class _TimePill extends StatelessWidget {
  const _TimePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.inkSoft,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Pestaña de un cuestionario: marcada en verde cuando es la activa, y con una
/// marca de verificación cuando ya está completado.
class _TestTab extends StatelessWidget {
  const _TestTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.done,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brandSoft : AppColors.chipBg,
      borderRadius: BorderRadius.circular(AppRadius.soft),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.soft),
            border: Border.all(
              color: selected ? AppColors.brand : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                done ? Icons.check_circle_rounded : icon,
                size: 16,
                color: selected ? AppColors.brandDark : AppColors.inkSoft,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? AppColors.brandDark : AppColors.inkSoft,
                    fontSize: 12,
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

/// Una opción de respuesta: número, texto y casilla; la elegida se pinta en
/// verde.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      label: '$value, $label',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? AppColors.brandSoft : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.soft),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.soft),
              border: Border.all(
                color: selected ? AppColors.brand : AppColors.border,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.brand : AppColors.chipBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? AppColors.brand : AppColors.border,
                    ),
                  ),
                  child: Text(
                    '$value',
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.inkSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected ? AppColors.brandDark : AppColors.ink,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.brand : Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? AppColors.brand : AppColors.border,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
