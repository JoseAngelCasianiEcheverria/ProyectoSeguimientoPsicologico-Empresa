import 'package:flutter/material.dart';

import 'design_system.dart';
import 'widgets.dart';

/// Verde de estado de la sala («Sala de Espera Segura», «Óptima», «Válido»).
///
/// Sale de la captura de diseño; es algo más apagado que el verde de marca.
const Color _kOk = Color(0xFF4F7355);

/// Borde de las píldoras de estado verdes.
const Color _kOkBorder = Color(0xFF6E8B72);

/// Regla de protocolo del bloque de validación, tal como llega en la captura.
///
/// Afirma una regla clínica, así que, como el resto de textos clínicos y
/// legales del proyecto, necesita verificación humana antes de publicarse.
const String _kProtocolRule =
    'Regla de protocolo: Las pruebas completadas >2h antes garantizan el '
    'encuadre clínico terapéutico y la sincronización con el historial del '
    'paciente.';

/// Aviso del pie, tal como llega en la captura de diseño.
///
/// Dice que la sesión no se graba: es una afirmación de privacidad y secreto
/// profesional, pendiente de verificación humana antes de publicarse.
const String _kVideoNotice =
    'Privacidad y transmisión de video: pendiente de verificación técnica y '
    'sujeta a secreto profesional. La sesión no se graba ni se almacena audio.';

/// Vista 9: Sala de Videollamada y Detalle.
///
/// Antesala de la consulta: previsualización de la cámara, quién atiende, la
/// validación clínica previa (los dos tests ya completados) y los accesos para
/// unirse o escribir a la terapeuta.
///
/// Es maqueta: el micrófono y la cámara de la previsualización sí se pueden
/// apagar y encender, pero no hay cámara ni videollamada reales. El botón de
/// ajustes, el de información, «Unirse a la Videollamada Ahora» y «Enviar
/// mensaje» solo avisan de que el flujo todavía no existe. Los datos son los de
/// la captura y coinciden con los del panel del paciente: la Dra. Casiani, hoy
/// a las 18:30 y los tests PHQ-9 y GAD-7 ya completados.
class PacienteSalaPage extends StatefulWidget {
  const PacienteSalaPage({super.key});

  @override
  State<PacienteSalaPage> createState() => _PacienteSalaPageState();
}

class _PacienteSalaPageState extends State<PacienteSalaPage> {
  bool _micOn = true;
  bool _cameraOn = true;

  /// Aviso de que el flujo todavía no existe, en vez de un botón muerto.
  void _pending(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSecureBadge(),
                    const SizedBox(height: 16),
                    _buildTitle(),
                    const SizedBox(height: 16),
                    _buildPreview(),
                    const SizedBox(height: 16),
                    _buildSpecialist(),
                    const SizedBox(height: 16),
                    _buildValidation(),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Unirse a la Videollamada Ahora',
                      icon: Icons.videocam_outlined,
                      minHeight: 48,
                      onPressed: () => _pending(
                        'La videollamada todavía no está disponible.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SoftButton(
                      label: 'Enviar mensaje breve a la Dra. Yani',
                      icon: Icons.chat_bubble_outline_rounded,
                      minHeight: 48,
                      backgroundColor: AppColors.chipBg,
                      foregroundColor: AppColors.ink,
                      borderColor: AppColors.border,
                      onPressed: () => _pending(
                        'Los mensajes todavía no están disponibles.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const PrivacyNotice(
                      text: _kVideoNotice,
                      background: AppColors.softFill,
                      icon: Icons.lock_outline_rounded,
                    ),
                  ],
                ),
              ),
            ),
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
        color: AppColors.canvas,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const AppBackButton(),
          const SizedBox(width: 12),
          const BrandLogo(size: 28, radius: 6),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Detalle De Sesión',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.wordmark.copyWith(
                color: AppColors.ink,
                fontSize: 17,
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SquareIconButton(
            icon: Icons.more_horiz_rounded,
            tooltip: 'Más opciones',
            size: 36,
            onPressed: () => _pending('Este menú todavía no está disponible.'),
          ),
        ],
      ),
    );
  }

  // --- Encabezado de la antesala -------------------------------------------

  Widget _buildSecureBadge() {
    return const Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _StatusPill(label: 'Sala de Espera Segura', dot: true),
        Text(
          'Conexión cifrada en tránsito',
          style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Antesala de Consulta',
          style: AppText.panelHeading.copyWith(
            color: AppColors.ink,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Comprueba tu entorno y dispositivos antes de ingresar.',
          style: AppText.body.copyWith(color: AppColors.inkSoft, fontSize: 14),
        ),
      ],
    );
  }

  // --- Previsualización de la cámara ---------------------------------------

  Widget _buildPreview() {
    return Container(
      height: 269,
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: [
          // No hay cámara real: un icono ocupa el lugar de la imagen.
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _cameraOn
                        ? Icons.person_rounded
                        : Icons.videocam_off_outlined,
                    size: 72,
                    color: Colors.white24,
                  ),
                  if (!_cameraOn) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Cámara desactivada',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Positioned(
            left: 12,
            top: 12,
            child: _PreviewChip(
              label: 'Previsualización propia',
              icon: Icons.videocam_outlined,
            ),
          ),
          const Positioned(
            right: 12,
            top: 12,
            child: _StatusPill(label: 'Óptima', icon: Icons.signal_cellular_alt_rounded),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SquareIconButton(
                  icon: _micOn ? Icons.mic_none_rounded : Icons.mic_off_rounded,
                  tooltip: _micOn ? 'Silenciar micrófono' : 'Activar micrófono',
                  size: 44,
                  foregroundColor: _micOn ? AppColors.ink : AppColors.error,
                  onPressed: () => setState(() => _micOn = !_micOn),
                ),
                const SizedBox(width: 10),
                SquareIconButton(
                  icon: _cameraOn
                      ? Icons.videocam_outlined
                      : Icons.videocam_off_outlined,
                  tooltip: _cameraOn ? 'Apagar cámara' : 'Encender cámara',
                  size: 44,
                  foregroundColor: _cameraOn ? AppColors.ink : AppColors.error,
                  onPressed: () => setState(() => _cameraOn = !_cameraOn),
                ),
                const SizedBox(width: 10),
                SquareIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: 'Ajustes de audio y video',
                  size: 44,
                  onPressed: () => _pending(
                    'Los ajustes de audio y video todavía no están disponibles.',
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
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          // La foto de la captura no existe como asset del proyecto: se
          // resuelve con las iniciales, igual que en el panel.
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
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
                    fontSize: 16,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: _kOk,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dra. Yani Casiani',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'En línea y lista en consultorio',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
                ),
                SizedBox(height: 2),
                Text(
                  'Hoy, 18:30 – 19:20 hrs',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SquareIconButton(
            icon: Icons.info_outline_rounded,
            tooltip: 'Información de la especialista',
            size: 36,
            backgroundColor: AppColors.canvas,
            onPressed: () => _pending(
              'La ficha de la especialista todavía no está disponible.',
            ),
          ),
        ],
      ),
    );
  }

  // --- Validación clínica previa --------------------------------------------

  Widget _buildValidation() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.brandSoft,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _kOkBorder),
                ),
                child: const Icon(
                  Icons.fact_check_outlined,
                  size: 14,
                  color: _kOk,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Validación Clínica Previa',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const _StatusPill(label: 'Completada'),
            ],
          ),
          const SizedBox(height: 12),
          const _CheckRow(
            title: 'Test pre-consulta PHQ-9',
            time: 'Completado 14:30 hrs',
          ),
          const SizedBox(height: 8),
          const _CheckRow(
            title: 'Test pre-consulta GAD-7',
            time: 'Completado 14:35 hrs',
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.chipBg,
              borderRadius: BorderRadius.circular(AppRadius.soft),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_open_rounded, size: 16, color: _kOk),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sala desbloqueada y lista para iniciar sesión sin '
                    'retrasos.',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _kProtocolRule,
            style: AppText.bodySmall.copyWith(color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(AppRadius.card),
    border: Border.all(color: AppColors.border),
  );
}

// --- Piezas de la pantalla ------------------------------------------------

/// Píldora de estado verde: «Sala de Espera Segura», «Óptima», «Completada»,
/// «Válido».
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, this.dot = false, this.icon});

  final String label;

  /// Punto verde a la izquierda del texto.
  final bool dot;

  /// Icono a la izquierda del texto; tiene prioridad sobre [dot].
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.brandSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kOkBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: _kOk),
            const SizedBox(width: 6),
          ] else if (dot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: _kOk,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
          ],
          Text(
            label,
            style: const TextStyle(
              color: _kOk,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta blanca sobre la previsualización: «Previsualización propia».
class _PreviewChip extends StatelessWidget {
  const _PreviewChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.ink),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila de un test ya completado: nombre, hora y píldora «Válido».
class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.title, required this.time});

  final String title;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppRadius.soft),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  time,
                  style: const TextStyle(
                    color: AppColors.inkSoft,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const _StatusPill(label: 'Válido'),
        ],
      ),
    );
  }
}
