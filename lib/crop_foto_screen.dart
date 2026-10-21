import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

/// Pantalla de ajuste de la foto de perfil.
///
/// La persona arrastra y hace zoom hasta dejar el recorte que quiere; lo que
/// se ve dentro del marco es exactamente lo que se sube. La captura se hace
/// del propio marco con `RenderRepaintBoundary`, asi que no hay dos recortes
/// que puedan discrepar (el de la vista y el que se guarda).
///
/// Fondo oscuro a proposito: es una herramienta, no una vista del portal, y el
/// negro deja que la foto sea lo unico con color.
class CropFotoScreen extends StatefulWidget {
  const CropFotoScreen({required this.bytes, super.key});

  /// Imagen original elegida en la galeria.
  final Uint8List bytes;

  @override
  State<CropFotoScreen> createState() => _CropFotoScreenState();
}

class _CropFotoScreenState extends State<CropFotoScreen> {
  /// Lado del PNG que se sube, en pixeles. Con 560 sobra para un avatar de
  /// 64-96 y el PNG se queda comodo por debajo del limite de 2 MB.
  static const double _salida = 560;

  static const double _maxZoom = 3;

  final _controlador = TransformationController();
  final _marco = GlobalKey();

  bool _capturando = false;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  double get _escala => _controlador.value.getMaxScaleOnAxis();

  /// Acerca o aleja alrededor del centro del marco.
  ///
  /// No basta con cambiar la escala: hay que componer el zoom con el
  /// desplazamiento que ya tenia, o la foto se vuelve al centro con cada
  /// pulsacion.
  void _zoom(double factor) {
    final caja = _marco.currentContext?.findRenderObject() as RenderBox?;
    if (caja == null) return;
    final actual = _escala;
    final objetivo = (actual * factor).clamp(1.0, _maxZoom);
    if ((objetivo - actual).abs() < .001) return;

    final centro = caja.size.center(Offset.zero);
    final proporcion = objetivo / actual;
    _controlador.value = Matrix4.identity()
      ..setTranslationRaw(centro.dx, centro.dy, 0)
      ..multiply(Matrix4.diagonal3Values(proporcion, proporcion, 1))
      ..multiply(Matrix4.translationValues(-centro.dx, -centro.dy, 0))
      ..multiply(_controlador.value);
  }

  Future<void> _subir() async {
    if (_capturando) return;
    setState(() => _capturando = true);
    try {
      final caja = _marco.currentContext?.findRenderObject();
      if (caja is! RenderRepaintBoundary) {
        throw StateError('el marco no esta montado');
      }
      final imagen = await caja.toImage(
        pixelRatio: _salida / caja.size.width,
      );
      final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
      imagen.dispose();
      if (!mounted) return;
      Navigator.of(context).pop(datos?.buffer.asUint8List());
    } catch (_) {
      if (!mounted) return;
      setState(() => _capturando = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No se pudo preparar la foto. Intenta de nuevo.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textPrimary,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final lado = (ancho - 48).clamp(200.0, 440.0);

    return Scaffold(
      backgroundColor: AppColors.textStrong,
      body: SafeArea(
        child: Column(
          children: [
            _barraSuperior(),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: lado,
                  height: lado,
                  child: Stack(
                    children: [
                      Positioned.fill(child: _marcoRecorte()),
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: _controlesZoom(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _pie(),
          ],
        ),
      ),
    );
  }

  Widget _barraSuperior() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('cerrarRecorte'),
            tooltip: 'Cerrar',
            onPressed:
                _capturando ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, size: 20),
            color: AppColors.surface,
          ),
          Expanded(
            child: Text(
              'Arrastra la imagen para ajustarla',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppColors.surface.withValues(alpha: .88),
              ),
            ),
          ),
          // Mismo ancho que el boton de cerrar, para que el texto quede
          // centrado de verdad y no corrido a la izquierda.
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _marcoRecorte() {
    return RepaintBoundary(
      key: _marco,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.standard),
        child: ColoredBox(
          color: AppColors.textPrimary,
          child: InteractiveViewer(
            transformationController: _controlador,
            minScale: 1,
            maxScale: _maxZoom,
            clipBehavior: Clip.hardEdge,
            child: SizedBox.expand(
              child: Image.memory(
                widget.bytes,
                key: const Key('imagenPorRecortar'),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textSecondaryAlt,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controlesZoom() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.textStrong.withValues(alpha: .78),
        borderRadius: BorderRadius.circular(AppRadii.standard),
        border: Border.all(color: AppColors.surface.withValues(alpha: .16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _botonZoom(
            key: const Key('acercarRecorte'),
            icono: Icons.add_rounded,
            etiqueta: 'Acercar',
            onTap: () => _zoom(1.35),
          ),
          Container(
            width: 22,
            height: 1,
            color: AppColors.surface.withValues(alpha: .18),
          ),
          _botonZoom(
            key: const Key('alejarRecorte'),
            icono: Icons.remove_rounded,
            etiqueta: 'Alejar',
            onTap: () => _zoom(1 / 1.35),
          ),
        ],
      ),
    );
  }

  Widget _botonZoom({
    required Key key,
    required IconData icono,
    required String etiqueta,
    required VoidCallback onTap,
  }) {
    return IconButton(
      key: key,
      tooltip: etiqueta,
      onPressed: _capturando ? null : onTap,
      icon: Icon(icono, size: 18),
      color: AppColors.surface,
    );
  }

  Widget _pie() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: FilledButton.icon(
          key: const Key('subirRecorte'),
          onPressed: _capturando ? null : _subir,
          icon: _capturando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : const Icon(Icons.upload_rounded, size: 18),
          label: Text(_capturando ? 'Preparando…' : 'Subir foto'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppComponentMetrics.buttonHeight),
          ),
        ),
      ),
    );
  }
}
