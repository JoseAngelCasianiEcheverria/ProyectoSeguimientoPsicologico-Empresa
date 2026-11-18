import 'package:flutter/material.dart';
import 'package:mindjora_clinica/models/analisis_ia.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/models/ficha_clinica.dart';
import 'package:mindjora_clinica/psychologist_tests_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';
import 'package:mindjora_clinica/shared/avisos.dart';
import 'package:mindjora_clinica/shared/widgets/app_header.dart';
import 'package:mindjora_clinica/shared/widgets/app_input.dart';
import 'package:mindjora_clinica/shared/widgets/app_modal.dart';
import 'package:mindjora_clinica/shared/widgets/app_scaffold.dart';
import 'package:mindjora_clinica/shared/widgets/surfaces.dart';
import 'package:mindjora_clinica/theme/tokens.dart';


/// Ficha clinica de una cita (RF11).
///
/// Una nota por cita. El psicologo elige entre SOAP y BIRP con un boton y
/// completa las cuatro secciones del formato. No se guarda hasta que las
/// cuatro tengan al menos [FichaClinica.minimoPalabrasPorSeccion] palabras.
class PsychologistClinicalRecordScreen extends StatefulWidget {
  const PsychologistClinicalRecordScreen({super.key, required this.cita});

  final Cita cita;

  @override
  State<PsychologistClinicalRecordScreen> createState() =>
      _PsychologistClinicalRecordScreenState();
}

class _PsychologistClinicalRecordScreenState
    extends State<PsychologistClinicalRecordScreen> {
  late final Map<FormatoNota, Map<String, TextEditingController>> _controles;

  FormatoNota _formato = FormatoNota.soap;
  FichaClinica? _guardada;
  bool _cargando = true;
  bool _guardando = false;
  bool _mostrarErrores = false;
  String? _error;

  /// Sugerencias de IA ya guardadas para esta cita.
  List<AnalisisIa> _analisis = const <AnalisisIa>[];
  bool _cargandoAnalisis = true;

  @override
  void initState() {
    super.initState();
    _controles = <FormatoNota, Map<String, TextEditingController>>{
      for (final formato in FormatoNota.values)
        formato: <String, TextEditingController>{
          for (final seccion in formato.secciones)
            seccion.clave: TextEditingController(),
        },
    };
    for (final porSeccion in _controles.values) {
      for (final controlador in porSeccion.values) {
        controlador.addListener(_alCambiar);
      }
    }
    _cargar();
    _cargarAnalisis();
  }

  /// Lee las sugerencias guardadas; si falla, la ficha sigue funcionando.
  Future<void> _cargarAnalisis() async {
    try {
      final analisis =
          await PsicologoData.resolver().analisisDeCita(widget.cita.id);
      if (!mounted) return;
      setState(() => _analisis = analisis);
    } catch (_) {
      // Sin sugerencias: la seccion queda con el boton para abrir los tests.
    } finally {
      if (mounted) setState(() => _cargandoAnalisis = false);
    }
  }

  Future<void> _abrirTests() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PsychologistTestsScreen()),
    );
    if (mounted) await _cargarAnalisis();
  }

  @override
  void dispose() {
    for (final porSeccion in _controles.values) {
      for (final controlador in porSeccion.values) {
        controlador.dispose();
      }
    }
    super.dispose();
  }

  void _alCambiar() {
    if (mounted) setState(() {});
  }

  Map<String, TextEditingController> get _campos => _controles[_formato]!;

  /// Hay cambios sin guardar en el formato visible.
  bool get _sucio {
    final guardada = _guardada;
    if (guardada == null) {
      return _formato != FormatoNota.soap ||
          _campos.values.any((controlador) => controlador.text.trim().isNotEmpty);
    }
    if (_formato != guardada.formato) return true;
    return _formato.secciones.any(
      (seccion) =>
          _campos[seccion.clave]!.text.trim() !=
          guardada.seccion(seccion.clave).trim(),
    );
  }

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
    _formato = ficha?.formato ?? FormatoNota.soap;
    for (final porSeccion in _controles.values) {
      for (final controlador in porSeccion.values) {
        if (controlador.text.isNotEmpty) controlador.text = '';
      }
    }
    if (ficha != null) {
      for (final seccion in ficha.formato.secciones) {
        _controles[ficha.formato]![seccion.clave]!.text =
            ficha.seccion(seccion.clave);
      }
    }
    _mostrarErrores = false;
  }

  void _showNotice(String message) => mostrarAviso(context, message);

  void _cambiarFormato() {
    if (_guardando) return;
    setState(() {
      _formato = _formato == FormatoNota.soap
          ? FormatoNota.birp
          : FormatoNota.soap;
      _mostrarErrores = false;
    });
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    final secciones = <String, String>{
      for (final seccion in _formato.secciones)
        seccion.clave: _campos[seccion.clave]!.text.trim(),
    };
    final faltantes = _formato.secciones.where(
      (seccion) =>
          FichaClinica.contarPalabras(secciones[seccion.clave]!) <
          FichaClinica.minimoPalabrasPorSeccion,
    );
    if (faltantes.isNotEmpty) {
      setState(() => _mostrarErrores = true);
      _showNotice(
        'Completa las cuatro secciones con al menos '
        '${FichaClinica.minimoPalabrasPorSeccion} palabras cada una.',
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final ficha = FichaClinica(
        idCita: widget.cita.id,
        formato: _formato,
        secciones: secciones,
        actualizadoEn: _guardada?.actualizadoEn,
      );
      await PsicologoData.resolver().guardarFicha(ficha);
      if (!mounted) return;

      // El borrador del otro formato no se guarda; se limpia para que no
      // parezca que quedo escrito en la ficha.
      for (final entrada in _controles.entries) {
        if (entrada.key == _formato) continue;
        for (final controlador in entrada.value.values) {
          controlador.clear();
        }
      }

      setState(() {
        _guardando = false;
        _guardada = ficha.copyWith(actualizadoEn: DateTime.now());
        _mostrarErrores = false;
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
    _aplicar(_guardada);
    setState(() {});
  }

  Future<void> _confirmarSalida() async {
    final salir = await showAppModal<bool>(
      context: context,
      title: 'Tienes cambios sin guardar',
      child: const Text('Si sales ahora, lo escrito en la ficha se pierde.'),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Seguir editando'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Salir sin guardar'),
        ),
      ],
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
      child: AppScaffold(
        header: AppHeader(
          title: 'Ficha clinica',
          leading: IconButton(
            tooltip: 'Volver',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          translucent: false,
        ),
        body: SafeArea(
          top: false,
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
          const SizedBox(height: AppSpacing.md),
          _apoyoIa(),
          const SizedBox(height: AppSpacing.md),
          _selectorFormato(),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < _formato.secciones.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            _campoSeccion(_formato.secciones[i]),
          ],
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

  /// Sugerencias de apoyo de la IA para la sesion, ya guardadas por cita.
  ///
  /// El analisis se pide desde los tests (Edge Function `analisis-test`); aqui
  /// solo se leen para que el psicologo las tenga delante al escribir la nota.
  Widget _apoyoIa() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text('Apoyo con IA', style: AppTypography.h4),
              ),
              if (_cargandoAnalisis)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_analisis.isEmpty)
            const Text(
              'Asigna un test al paciente; el resultado y la sugerencia de IA '
              'aparecerán aquí cuando lo complete.',
              style: AppTypography.caption,
            )
          else
            for (var i = 0; i < _analisis.length; i++) ...[
              if (i > 0) const Divider(height: AppSpacing.lg),
              TarjetaAnalisis(analisis: _analisis[i]),
            ],
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: _abrirTests,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(
                AppComponentMetrics.buttonHeight,
              ),
            ),
            child: const Text('Asignar test'),
          ),
        ],
      ),
    );
  }

  /// Boton que intercambia SOAP y BIRP.
  ///
  /// Cada formato conserva su borrador mientras no se guarde, para que el
  /// intercambio no borre lo escrito por error.
  Widget _selectorFormato() {
    final alterno = _formato == FormatoNota.soap
        ? FormatoNota.birp
        : FormatoNota.soap;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.description_outlined,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(_formato.titulo, style: AppTypography.h4),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: AppSemanticColors.successBg,
                  border: Border.all(
                    color: AppSemanticColors.successFg.withValues(alpha: .35),
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                ),
                child: Text(
                  _formato.codigo,
                  style: AppTypography.micro.copyWith(
                    color: AppSemanticColors.successFg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(_formato.descripcion, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cada seccion necesita al menos '
            '${FichaClinica.minimoPalabrasPorSeccion} palabras.',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondaryAlt2,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('formatoToggle'),
            onPressed: _guardando ? null : _cambiarFormato,
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text('Cambiar a ${alterno.titulo}'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.brand,
              side: const BorderSide(color: AppColors.brand),
              minimumSize: const Size(0, AppComponentMetrics.buttonHeight),
            ),
          ),
        ],
      ),
    );
  }

  Widget _campoSeccion(SeccionNota seccion) {
    final controlador = _campos[seccion.clave]!;
    final palabras = FichaClinica.contarPalabras(controlador.text);
    final suficiente = palabras >= FichaClinica.minimoPalabrasPorSeccion;
    final error = _mostrarErrores && !suficiente
        ? 'Escribe al menos ${FichaClinica.minimoPalabrasPorSeccion} palabras.'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextArea(
          label: '${seccion.clave} - ${seccion.titulo}',
          fieldKey: Key('seccion_${seccion.clave}'),
          controller: controlador,
          hintText: seccion.ayuda,
          errorText: error,
          enabled: !_guardando,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '$palabras/${FichaClinica.minimoPalabrasPorSeccion} palabras',
            style: AppTypography.micro.copyWith(
              color: suficiente
                  ? AppSemanticColors.successFg
                  : AppColors.textSecondary,
              fontWeight: suficiente ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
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
            '$fechaTexto Â· ${cita.modalidad.etiqueta}',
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
