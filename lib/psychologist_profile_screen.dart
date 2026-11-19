import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/core/elegir_imagen.dart';
import 'package:mindjora_clinica/core/iniciales.dart';
import 'package:mindjora_clinica/models/perfil_psicologo.dart';
import 'package:mindjora_clinica/psychologist_practice_settings_screen.dart';
import 'package:mindjora_clinica/repositories/auth_service.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';
import 'package:mindjora_clinica/shared/avisos.dart';
import 'package:mindjora_clinica/shared/widgets/app_input.dart';
import 'package:mindjora_clinica/shared/widgets/app_scaffold.dart';
import 'package:mindjora_clinica/shared/widgets/surfaces.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

/// Firma del cambio de contrasena.
///
/// Devuelve `null` si salio bien o el texto a mostrar si fallo. Se inyecta en
/// los tests: el servicio real necesita red y sesion de Supabase.
typedef CambiarClave = Future<String?> Function(String actual, String nueva);

/// Firma de la eleccion de foto: galeria mas recorte.
///
/// Devuelve el PNG listo para subir, o `null` si se cancela. Se inyecta en los
/// tests para no abrir el selector ni la pantalla de recorte.
typedef ElegirFoto = Future<Uint8List?> Function(BuildContext context);

/// Pantalla de perfil del psicologo.
///
/// Aqui se edita lo unico que la cuenta puede escribir de si misma:
/// `usuario.nombre`. La contraseña va por Auth y las tarifas por la pantalla de
/// practica.
///
/// Las credenciales (titulo, colegiatura, telefono, enfoques) se **leen** de
/// `solicitud_psicologo` y no se editan: la migracion 14 las saco de
/// `psicologo` porque esa tabla la ve cualquier cuenta autenticada, y la
/// politica `solicitud_update` deja el cambio solo al administrador. Esa es
/// justamente la razon por la que la colegiatura vale algo: la valido alguien.
class PsychologistProfileScreen extends StatefulWidget {
  const PsychologistProfileScreen({
    super.key,
    this.onLogout,
    this.cambiarClave,
    this.elegirFoto,
    this.embedded = false,
  });

  /// `true` cuando la pantalla vive dentro de una pestaña del portal: no lleva
  /// `Scaffold` propio ni intercepta el gesto de volver.
  final bool embedded;

  /// Cierre de sesion. Lo pone el Inicio, que es quien conoce el navegador
  /// raiz; sin el, la tarjeta de sesion no se dibuja.
  final VoidCallback? onLogout;

  /// Cambio de contrasena. Si es `null` se usa [AuthService].
  final CambiarClave? cambiarClave;

  /// Selector de foto. Si es `null` se abre el del sistema.
  final ElegirFoto? elegirFoto;

  @override
  State<PsychologistProfileScreen> createState() =>
      _PsychologistProfileScreenState();
}

class _PsychologistProfileScreenState extends State<PsychologistProfileScreen> {
  final _nombre = TextEditingController();

  int? _id;
  PerfilPsicologo? _perfil;

  /// Nombre tal como esta guardado. Se compara contra el campo para saber si
  /// hay cambios pendientes.
  String? _nombreGuardado;

  bool _cargando = true;
  String? _errorCarga;
  bool _guardando = false;
  bool _subiendoFoto = false;
  String? _errorNombre;

  @override
  void initState() {
    super.initState();
    _nombre.addListener(_alCambiarTexto);
    _cargar();
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  bool get _sucio =>
      _nombreGuardado != null && _nombre.text.trim() != _nombreGuardado;

  void _alCambiarTexto() {
    // El error se limpia al escribir: dejarlo fijo mientras la persona
    // corrige es una forma de discutir con ella.
    if (_errorNombre == null || _nombre.text.trim().isEmpty) {
      setState(() {});
      return;
    }
    setState(() => _errorNombre = null);
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final fuente = PsicologoData.resolver();
      final id = await fuente.idPsicologo();
      final perfil = await fuente.perfil(id);
      if (!mounted) return;

      _id = id;
      _perfil = perfil;
      _nombre.text = perfil.nombre;
      _nombreGuardado = perfil.nombre.trim();
      setState(() {
        _cargando = false;
        _errorNombre = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _errorCarga =
            e is RepositoryException ? e.message : 'No se pudo cargar tu perfil.';
      });
    }
  }

  void _showNotice(String message) => mostrarAviso(context, message);

  bool _validar() {
    final nombre = _nombre.text.trim();
    String? error;
    if (nombre.isEmpty) {
      error = 'Escribe tu nombre.';
    } else if (nombre.length < 3) {
      error = 'Escribe el nombre completo.';
    }
    setState(() => _errorNombre = error);
    return error == null;
  }

  Future<void> _guardar() async {
    final id = _id;
    if (id == null || _guardando || !_validar()) return;

    setState(() => _guardando = true);
    try {
      final nombre = _nombre.text.trim();
      await PsicologoData.resolver().actualizarNombre(id, nombre);
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _nombreGuardado = nombre;
        // Se refleja en lo ya cargado para que descartar vuelva a este valor.
        _perfil = _perfil?.copyWith(nombre: nombre);
      });
      _showNotice('Perfil actualizado.');
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      _showNotice(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      _showNotice('No se pudieron guardar los cambios. Intenta de nuevo.');
    }
  }

  void _descartar() {
    final guardado = _nombreGuardado;
    if (guardado == null) return;
    setState(() {
      _nombre.text = guardado;
      _errorNombre = null;
    });
  }

  Future<bool> _confirmarSalida() async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tienes cambios sin guardar'),
        content: const Text(
          'Si sales ahora, los cambios de esta pantalla se pierden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Seguir editando'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Salir sin guardar'),
          ),
        ],
      ),
    );
    return salir ?? false;
  }

  void _abrirTarifas() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PsychologistPracticeSettingsScreen(
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  /// Elige una foto, deja ajustarla y la sube.
  ///
  /// No toca la barra de guardar: la foto se guarda sola al confirmar el
  /// recorte. Mezclar una accion inmediata con un formulario pendiente haria
  /// que "Descartar" pareciera que tambien revierte la foto.
  Future<void> _cambiarFoto() async {
    final id = _id;
    if (id == null || _subiendoFoto) return;

    Uint8List? recorte;
    try {
      recorte = await (widget.elegirFoto ?? elegirFotoPerfil)(context);
    } catch (_) {
      if (mounted) _showNotice('No se pudo abrir la galería.');
      return;
    }
    if (recorte == null || recorte.isEmpty || !mounted) return;

    if (recorte.length > 2 * 1024 * 1024) {
      _showNotice('La foto pesa más de 2 MB. Elige una más liviana.');
      return;
    }

    setState(() => _subiendoFoto = true);
    try {
      final url = await PsicologoData.resolver().actualizarAvatar(
        id,
        bytes: recorte,
        extension: 'png',
      );
      if (!mounted) return;
      setState(() {
        _subiendoFoto = false;
        _perfil = _perfil?.copyWith(fotoUrl: url);
      });
      _showNotice('Foto actualizada.');
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _subiendoFoto = false);
      _showNotice(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _subiendoFoto = false);
      _showNotice('No se pudo subir la foto. Intenta de nuevo.');
    }
  }

  Future<void> _cambiarClave() async {
    final cambio = widget.cambiarClave ??
        (String actual, String nueva) =>
            AuthService().cambiarContrasena(actual: actual, nueva: nueva);
    final hecho = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoClave(cambiar: cambio),
    );
    if (hecho == true && mounted) _showNotice('Contraseña actualizada.');
  }

  Future<void> _cerrarSesion() async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Tendrás que volver a entrar con tu correo y tu contraseña.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (salir == true) widget.onLogout?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      // En una pestana el estado se conserva al cambiar de tab: no hace falta
      // interceptar el gesto de volver, pero la barra de guardar sigue visible
      // encima de la navegacion inferior.
      return Column(
        children: [
          Expanded(
            child: SafeArea(
              child: _cargando ? _vistaCargando() : _errorOCuerpo(),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animacion) => SizeTransition(
              sizeFactor: animacion,
              alignment: Alignment.bottomCenter,
              child: FadeTransition(opacity: animacion, child: child),
            ),
            child: _sucio && !_cargando
                ? _BarraGuardar(
                    key: const ValueKey('barraGuardar'),
                    guardando: _guardando,
                    onGuardar: _guardar,
                    onDescartar: _descartar,
                  )
                : const SizedBox.shrink(key: ValueKey('sinBarra')),
          ),
        ],
      );
    }

    return PopScope(
      // Con cambios sin guardar, salir pide confirmacion. Sin esto, el gesto
      // de volver del sistema borraba el formulario sin decir nada.
      canPop: !_sucio,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // El navegador se toma antes del await: el contexto del `build` no es
        // el del State, y usarlo despues de un dialogo dispara el aviso de
        // `use_build_context_synchronously`.
        final navigator = Navigator.of(context);
        final salir = await _confirmarSalida();
        if (!mounted || !salir) return;
        navigator.pop();
      },
      child: AppScaffold(
        body: SafeArea(child: _cargando ? _vistaCargando() : _errorOCuerpo()),
        // La barra aparece solo cuando hay algo que guardar. Se desliza desde
        // abajo, que es el momento de la pantalla: el resto no se mueve.
        bottomNavigationBar: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animacion) => SizeTransition(
            sizeFactor: animacion,
            alignment: Alignment.bottomCenter,
            child: FadeTransition(opacity: animacion, child: child),
          ),
          child: _sucio && !_cargando
              ? _BarraGuardar(
                  key: const ValueKey('barraGuardar'),
                  guardando: _guardando,
                  onGuardar: _guardar,
                  onDescartar: _descartar,
                )
              : const SizedBox.shrink(key: ValueKey('sinBarra')),
        ),
      ),
    );
  }

  Widget _vistaCargando() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(height: AppSpacing.md),
          Text('Cargando tu perfil…', style: AppTypography.caption),
        ],
      ),
    );
  }

  Widget _errorOCuerpo() {
    final error = _errorCarga;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_off_outlined,
                    color: AppSemanticColors.criticalFg,
                    size: 28,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'No se pudo abrir tu perfil',
                    style: AppTypography.h3,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    error,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondaryAlt,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    key: const Key('reintentarPerfil'),
                    onPressed: _cargar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return _cuerpo();
  }

  Widget _cuerpo() {
    final ancho = MediaQuery.sizeOf(context).width;
    final margen = ancho < 600 ? 16.0 : 32.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(margen, 8, margen, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecera(),
              const SizedBox(height: AppSpacing.lg),
              _vistaPrevia(),
              const SizedBox(height: AppSpacing.md),
              _tarjetaDatos(),
              const SizedBox(height: AppSpacing.md),
              _tarjetaCuenta(),
              const SizedBox(height: AppSpacing.md),
              _tarjetaPractica(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cabecera() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          style: IconButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.standard),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text('Mi perfil', style: AppTypography.h1),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Aquí están tus datos de cuenta, tu perfil profesional y el acceso a la app.',
          style: AppTypography.body.copyWith(color: AppColors.textSecondaryAlt),
        ),
      ],
    );
  }

  /// Tarjeta de arriba: se arma con el nombre que hay escrito ahora mismo, no
  /// con el guardado. Asi se ve como va a quedar antes de guardar.
  Widget _vistaPrevia() {
    final perfil = _perfil;
    if (perfil == null) return const SizedBox.shrink();

    final nombre = _nombre.text.trim().isEmpty ? 'Tu nombre' : _nombre.text.trim();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AvatarEditable(
            iniciales: iniciales(nombre),
            fotoUrl: perfil.fotoUrl,
            subiendo: _subiendoFoto,
            onTap: _cambiarFoto,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: AppTypography.h2),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  perfil.tituloProfesional ?? perfil.descripcion,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondaryAlt,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _Etiqueta(texto: perfil.descripcion),
                    if (perfil.altaValidada)
                      const _Etiqueta(texto: 'Alta validada')
                    else if (perfil.estadoSolicitud == 'PENDIENTE')
                      const _Etiqueta(texto: 'Validación pendiente'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaDatos() {
    final perfil = _perfil;
    final sinFicha = perfil != null &&
        perfil.tituloProfesional == null &&
        perfil.numeroColegiatura == null &&
        perfil.telefono == null &&
        perfil.enfoques.isEmpty;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Datos del perfil', style: AppTypography.h3),
          const SizedBox(height: AppSpacing.xxs),
          const Text(
            'Así apareces en tu agenda.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppInput(
            label: 'Nombre completo',
            fieldKey: const Key('campoPerfilNombre'),
            controller: _nombre,
            enabled: !_guardando,
            errorText: _errorNombre,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.name],
            onSubmitted: (_) {
              if (_sucio) _guardar();
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppDivider(),
          const SizedBox(height: AppSpacing.md),
          if (sinFicha)
            Text(
              'Todavía no tienes ficha profesional. Los datos se registran al crear la cuenta y los revisa el equipo de administración.',
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondaryAlt,
              ),
            )
          else if (perfil != null)
            ...<Widget>[
              _DatoLectura(
                icono: Icons.badge_outlined,
                etiqueta: 'Título profesional',
                valor: perfil.tituloProfesional,
              ),
              const SizedBox(height: AppSpacing.md),
              _DatoLectura(
                icono: Icons.verified_outlined,
                etiqueta: 'Número de colegiatura',
                valor: perfil.numeroColegiatura,
              ),
              const SizedBox(height: AppSpacing.md),
              _DatoLectura(
                icono: Icons.phone_outlined,
                etiqueta: 'Teléfono de contacto',
                valor: perfil.telefono,
              ),
              if (perfil.enfoques.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                const Text('Enfoques terapéuticos', style: AppTypography.caption),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final enfoque in perfil.enfoques)
                      _Etiqueta(texto: enfoque),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: AppColors.textSecondaryAlt,
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'El equipo de administración revisa y valida tus datos profesionales. Si algo está mal, escríbenos.',
                      style: AppTypography.caption,
                    ),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }

  Widget _tarjetaCuenta() {
    final email = _perfil?.email;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cuenta y acceso', style: AppTypography.h3),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const Icon(
                Icons.mail_outline_rounded,
                size: 20,
                color: AppColors.textSecondaryAlt,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Correo de acceso', style: AppTypography.caption),
                    const SizedBox(height: 2),
                    Text(
                      email ?? 'Sin correo registrado',
                      style: AppTypography.body,
                    ),
                  ],
                ),
              ),
              const _Etiqueta(texto: 'Solo lectura'),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: AppDivider(),
          ),
          Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 20,
                color: AppColors.textSecondaryAlt,
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Contraseña', style: AppTypography.caption),
                    SizedBox(height: 2),
                    Text('••••••••••', style: AppTypography.body),
                  ],
                ),
              ),
              TextButton(
                key: const Key('cambiarClave'),
                onPressed: _cambiarClave,
                child: const Text('Cambiar'),
              ),
            ],
          ),
          if (widget.onLogout != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: AppDivider(),
            ),
            Row(
              children: [
                const Icon(
                  Icons.logout_rounded,
                  size: 20,
                  color: AppColors.textSecondaryAlt,
                ),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sesión', style: AppTypography.caption),
                      SizedBox(height: 2),
                      Text(
                        'Este dispositivo',
                        style: AppTypography.body,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('cerrarSesionDesdePerfil'),
                  onPressed: _cerrarSesion,
                  style: TextButton.styleFrom(
                    foregroundColor: AppSemanticColors.destructiveStrong,
                  ),
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _tarjetaPractica() {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.payments_outlined,
                size: 20,
                color: AppColors.textSecondaryAlt,
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Práctica y tarifas', style: AppTypography.h4),
                    SizedBox(height: 2),
                    Text(
                      'Modalidades, honorarios y horario semanal.',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('abrirTarifasDesdePerfil'),
            onPressed: _abrirTarifas,
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Gestionar tarifas y disponibilidad'),
          ),
        ],
      ),
    );
  }
}

/// Avatar del perfil con la accion de cambiar la foto.
///
/// La foto se carga por URL publica del bucket; si falla (sin red, archivo
/// borrado o bucket sin aplicar) cae a las iniciales en vez de dejar un hueco.
class _AvatarEditable extends StatelessWidget {
  const _AvatarEditable({
    required this.iniciales,
    required this.fotoUrl,
    required this.subiendo,
    required this.onTap,
  });

  final String iniciales;
  final String? fotoUrl;
  final bool subiendo;
  final VoidCallback onTap;

  static const double _tamano = 64;

  @override
  Widget build(BuildContext context) {
    final url = fotoUrl;
    return Tooltip(
      message: subiendo ? 'Subiendo foto…' : 'Cambiar foto',
      child: Semantics(
        button: true,
        label: 'Cambiar foto de perfil',
        child: InkWell(
          key: const Key('cambiarFotoPerfil'),
          onTap: subiendo ? null : onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: _tamano,
            height: _tamano,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipOval(
                    child: Container(
                      color: AppColors.backgroundSoft2,
                      alignment: Alignment.center,
                      child: url == null
                          ? _iniciales()
                          : Image.network(
                              url,
                              key: const Key('fotoPerfil'),
                              width: _tamano,
                              height: _tamano,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => _iniciales(),
                            ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                if (subiendo)
                  Positioned.fill(
                    child: ClipOval(
                      child: ColoredBox(
                        color: AppColors.textPrimary.withValues(alpha: .45),
                        child: const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                    child: const Icon(
                      Icons.photo_camera_outlined,
                      size: 12,
                      color: AppColors.surface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _iniciales() {
    return Text(
      iniciales,
      style: AppTypography.h2.copyWith(
        fontSize: 21,
        letterSpacing: 0.4,
      ),
    );
  }
}

/// Fila de un dato que no se edita aqui.
///
/// Se dibuja como texto, no como un campo deshabilitado: un input gris invita
/// a intentar escribir; esto se lee como un hecho.
class _DatoLectura extends StatelessWidget {
  const _DatoLectura({
    required this.icono,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icono;
  final String etiqueta;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 20, color: AppColors.textSecondaryAlt),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(etiqueta, style: AppTypography.caption),
              const SizedBox(height: 2),
              Text(
                valor ?? 'Sin registrar',
                style: AppTypography.body.copyWith(
                  color: valor == null ? AppColors.textSecondary : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pastilla de estado del perfil. Fondo suave, texto de 11, sin borde: el
/// borde se reserva para los controles.
class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Text(
        texto,
        style: AppTypography.micro.copyWith(
          color: AppColors.textSecondaryAlt,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Barra de guardado. Solo existe cuando hay cambios pendientes: un boton
/// deshabilitado permanente no dice nada.
class _BarraGuardar extends StatelessWidget {
  const _BarraGuardar({
    required this.guardando,
    required this.onGuardar,
    required this.onDescartar,
    super.key,
  });

  final bool guardando;
  final VoidCallback onGuardar;
  final VoidCallback onDescartar;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: SafeArea(
        top: false,
        // `Align` con heightFactor y no `Center`: dentro de
        // `bottomNavigationBar` el Scaffold da altura maxima de toda la
        // pantalla, y un `Center` ocupa ese alto completo. Eso desplazaba el
        // SnackBar flotante fuera de la vista.
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Row(
              children: [
                TextButton(
                  key: const Key('descartarPerfil'),
                  onPressed: guardando ? null : onDescartar,
                  child: const Text('Descartar'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    key: const Key('guardarPerfil'),
                    onPressed: guardando ? null : onGuardar,
                    child: guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surface,
                            ),
                          )
                        : const Text('Guardar cambios'),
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

/// Dialogo de cambio de contrasena.
///
/// Vive aparte por el estado propio: tres campos, dos validaciones y el error
/// que devuelve el servicio.
class _DialogoClave extends StatefulWidget {
  const _DialogoClave({required this.cambiar});

  final CambiarClave cambiar;

  @override
  State<_DialogoClave> createState() => _DialogoClaveState();
}

class _DialogoClaveState extends State<_DialogoClave> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _repetir = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _repetir.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando) return;
    final actual = _actual.text;
    final nueva = _nueva.text;

    String? error;
    if (actual.isEmpty) {
      error = 'Escribe tu contraseña actual.';
    } else if (nueva.length < 8) {
      error = 'La contraseña nueva necesita al menos 8 caracteres.';
    } else if (nueva != _repetir.text) {
      error = 'La repetición no coincide.';
    } else if (nueva == actual) {
      error = 'La contraseña nueva tiene que ser distinta de la actual.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    setState(() {
      _enviando = true;
      _error = null;
    });
    final respuesta = await widget.cambiar(actual, nueva);
    if (!mounted) return;
    if (respuesta != null) {
      setState(() {
        _enviando = false;
        _error = respuesta;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cambiar contraseña'),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width < 600 ? double.maxFinite : 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppInput(
              label: 'Contraseña actual',
              fieldKey: const Key('claveActual'),
              controller: _actual,
              obscureText: true,
              enabled: !_enviando,
              autofillHints: const [AutofillHints.password],
            ),
            const SizedBox(height: AppSpacing.md),
            AppInput(
              label: 'Contraseña nueva',
              fieldKey: const Key('claveNueva'),
              controller: _nueva,
              obscureText: true,
              enabled: !_enviando,
              helperText: 'Al menos 8 caracteres.',
            ),
            const SizedBox(height: AppSpacing.md),
            AppInput(
              label: 'Repite la contraseña nueva',
              fieldKey: const Key('claveRepetir'),
              controller: _repetir,
              obscureText: true,
              enabled: !_enviando,
              errorText: _error,
              onSubmitted: (_) => _enviar(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('confirmarClave'),
          onPressed: _enviando ? null : _enviar,
          child: _enviando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : const Text('Cambiar contraseña'),
        ),
      ],
    );
  }
}
