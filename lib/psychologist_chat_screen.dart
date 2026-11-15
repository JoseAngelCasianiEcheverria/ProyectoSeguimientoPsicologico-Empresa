import 'package:flutter/material.dart';

import 'core/iniciales.dart';
import 'models/mensaje_chat.dart';
import 'repositories/psicologo_data_source.dart';
import 'shared/avisos.dart';
import 'theme/tokens.dart';

/// Chat privado entre el psicologo y un paciente.
///
/// Se abre desde una alerta. El hilo es unico por par psicologo-paciente y no
/// hay que crearlo antes: la primera escritura inserta la fila.
///
/// La privacidad la sostiene la RLS de Supabase. No es cifrado extremo a
/// extremo: el servidor puede leer el contenido, asi que la pantalla no lo
/// promete.
class PsychologistChatScreen extends StatefulWidget {
  const PsychologistChatScreen({
    super.key,
    required this.idPsicologo,
    required this.idPaciente,
    required this.nombrePaciente,
  });

  final int idPsicologo;
  final int idPaciente;
  final String nombrePaciente;

  @override
  State<PsychologistChatScreen> createState() => _PsychologistChatScreenState();
}

class _PsychologistChatScreenState extends State<PsychologistChatScreen> {
  final TextEditingController _controlador = TextEditingController();

  List<MensajeChat> _mensajes = const <MensajeChat>[];
  bool _cargando = true;
  bool _enviando = false;
  String? _error;
  void Function()? _cancelarEscucha;

  /// Evita dos descargas del hilo a la vez: al enviar un mensaje y llegar el
  /// aviso de Realtime se pedian los 200 mensajes dos veces.
  bool _descargando = false;
  bool _recargarPendiente = false;

  @override
  void initState() {
    super.initState();
    _cargar();
    _escuchar();
  }

  @override
  void dispose() {
    _cancelarEscucha?.call();
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    if (_descargando) {
      // Se pide otra vuelta al terminar la que esta en curso, para no perder
      // el mensaje que acaba de llegar.
      _recargarPendiente = true;
      return;
    }
    _descargando = true;
    try {
      do {
        _recargarPendiente = false;
        try {
          final mensajes = await PsicologoData.resolver()
              .mensajesChat(widget.idPsicologo, widget.idPaciente);
          if (!mounted) return;
          setState(() {
            _mensajes = mensajes;
            _cargando = false;
            _error = null;
          });
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _cargando = false;
            _error = e is RepositoryException
                ? e.message
                : 'No se pudo cargar la conversación.';
          });
        }
      } while (_recargarPendiente && mounted);
    } finally {
      _descargando = false;
    }
  }

  Future<void> _escuchar() async {
    try {
      final cancelar = await PsicologoData.resolver().escucharChat(
        widget.idPsicologo,
        widget.idPaciente,
        _cargar,
      );
      if (!mounted) {
        cancelar();
        return;
      }
      _cancelarEscucha = cancelar;
    } catch (_) {
      // Sin Realtime el chat sigue funcionando: se actualiza al enviar y al
      // volver a abrir la pantalla.
    }
  }

  Future<void> _enviar() async {
    final texto = _controlador.text.trim();
    if (texto.isEmpty || _enviando) return;

    setState(() => _enviando = true);
    try {
      await PsicologoData.resolver().enviarMensajeChat(
        idPsicologo: widget.idPsicologo,
        idPaciente: widget.idPaciente,
        texto: texto,
      );
      _controlador.clear();
      await _cargar();
    } catch (e) {
      if (mounted) {
        mostrarAviso(
          context,
          e is RepositoryException ? e.message : 'No se pudo enviar el mensaje.',
          color: AppColors.textPrimary,
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: AppColors.background,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.backgroundSoft2,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              child: Text(
                iniciales(widget.nombrePaciente),
                style: AppTypography.caption.copyWith(
                  color: AppColors.brand,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.nombrePaciente,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.h4,
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'Conversación privada',
                        style: AppTypography.micro.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Expanded(child: _cuerpo()),
                _entrada(),
              ],
            ),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const Icon(
                Icons.forum_outlined,
                size: 40,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondaryAlt2,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton(
                key: const Key('chatRetryButton'),
                onPressed: () {
                  setState(() {
                    _cargando = true;
                    _error = null;
                  });
                  _cargar();
                },
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_mensajes.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const Icon(
                Icons.mark_chat_unread_outlined,
                size: 40,
                color: AppColors.brand,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Aún no hay mensajes', style: AppTypography.h4),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Escribe el primero para contactar a ${widget.nombrePaciente}.',
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondaryAlt2,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      key: const Key('chatMessageList'),
      reverse: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      itemCount: _mensajes.length,
      itemBuilder: (context, index) =>
          _burbuja(_mensajes[_mensajes.length - 1 - index]),
    );
  }

  Widget _burbuja(MensajeChat mensaje) {
    final esMio = mensaje.autorId == widget.idPsicologo;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Align(
        alignment: esMio ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.82,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: esMio ? AppColors.brand : AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadii.standard + 4),
              topRight: const Radius.circular(AppRadii.standard + 4),
              bottomLeft: Radius.circular(
                esMio ? AppRadii.standard + 4 : AppRadii.chip,
              ),
              bottomRight: Radius.circular(
                esMio ? AppRadii.chip : AppRadii.standard + 4,
              ),
            ),
            border: esMio ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment:
                esMio ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(
                mensaje.texto,
                style: AppTypography.body.copyWith(
                  color: esMio ? Colors.white : AppColors.textPrimary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _hora(mensaje.fecha),
                style: AppTypography.micro.copyWith(
                  color: esMio
                      ? Colors.white.withValues(alpha: 0.75)
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entrada() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: const Key('chatInput'),
              controller: _controlador,
              enabled: !_enviando,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _enviar(),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Escribe un mensaje...',
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                border: OutlineInputBorder(
                  borderSide: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadii.standard),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadii.standard),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controlador,
            builder: (context, valor, _) {
              final puede = valor.text.trim().isNotEmpty && !_enviando;
              return IconButton.filled(
                key: const Key('sendChatButton'),
                onPressed: puede ? _enviar : null,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  disabledBackgroundColor: AppColors.borderDisabled,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                ),
                icon: _enviando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              );
            },
          ),
        ],
      ),
    );
  }

  String _hora(DateTime fecha) {
    final local = fecha.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
