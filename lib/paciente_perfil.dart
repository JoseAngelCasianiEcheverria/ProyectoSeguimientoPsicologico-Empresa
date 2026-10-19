import 'package:flutter/material.dart';

import 'design_system.dart';
import 'paciente_agenda.dart';
import 'paciente_diario.dart';
import 'paciente_inicio.dart';
import 'paciente_login.dart';
import 'paciente_notificaciones.dart';
import 'widgets.dart';

/// La captura es maqueta: lo que todavía no tiene flujo conserva el aspecto.
void _noop() {}

/// Borde de las superficies verdes (píldoras e iconos con fondo).
///
/// Es el mismo del panel en modo claro; se toma de [PanelTokens] para no
/// repetir el hex.
final Color _accentBorder = PanelTokens.light().accentBorder;

/// Vista: perfil del paciente y red de apoyo.
///
/// Ficha del paciente, acompañante vinculado con su matriz de permisos y los
/// accesos de gestión y documentación. Como el diario y el directorio de
/// especialistas, es una vista de una sola apariencia: usa [AppColors]
/// directamente y la barra inferior compartida con «Perfil» marcado.
///
/// Es maqueta: los datos son los de la captura y, salvo «Cerrar Sesión» (que
/// vuelve al login), la campana (que abre las notificaciones) y la barra
/// inferior, sus botones solo conservan el aspecto. Las fotos de la captura
/// no existen como asset del proyecto, así que el paciente y el acompañante
/// se resuelven con sus iniciales, igual que la profesional del panel.
class PacientePerfilPage extends StatelessWidget {
  const PacientePerfilPage({super.key});

  /// «Inicio» deshace un solo empuje (el panel queda debajo); «Agenda» y
  /// «Diario» sustituyen esta pantalla para que las pestañas no se apilen.
  /// «Perfil» es esta misma pantalla: el toque va, pero la vista no cambia.
  void _openTab(BuildContext context, int index) {
    final navigator = Navigator.of(context);
    switch (index) {
      case 0:
        if (navigator.canPop()) {
          navigator.pop();
        } else {
          navigator.push(
            MaterialPageRoute<void>(builder: (_) => const PacienteInicioPage()),
          );
        }
      case 1:
        navigator.pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const PacienteAgendaPage()),
        );
      case 2:
        navigator.pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const PacienteDiarioPage()),
        );
    }
  }

  /// La campana de la cabecera abre el centro de notificaciones.
  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PacienteNotificacionesPage(),
      ),
    );
  }

  /// Vuelve al login y vacía el historial, para que atrás no regrese al perfil.
  void _logout(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const PacienteLoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    _buildTopBar(context),
                    const SizedBox(height: 18),
                    _buildProfileCard(),
                    const SizedBox(height: 16),
                    _buildSupportNetwork(),
                    const SizedBox(height: 16),
                    _buildManagement(),
                    const SizedBox(height: 16),
                    _buildLogout(context),
                    const SizedBox(height: 20),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
            PanelBottomNav(
              selectedIndex: 3,
              backgroundColor: Colors.white,
              borderColor: AppColors.border,
              selectedColor: AppColors.brand,
              idleColor: AppColors.textFaint,
              onTabSelected: (index) => _openTab(context, index),
            ),
          ],
        ),
      ),
    );
  }

  // --- Cabecera ----------------------------------------------------------

  Widget _buildTopBar(BuildContext context) {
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
                'Mi Perfil',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
          onPressed: () => _openNotifications(context),
          badge: true,
        ),
        const SizedBox(width: 9),
        const _InitialsButton(initials: 'KZ'),
      ],
    );
  }

  // --- Ficha del paciente ------------------------------------------------

  Widget _buildProfileCard() {
    return _PerfilCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const _Avatar(initials: 'KZ', size: 84, verified: true),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Karen Lucía Zapata Castillo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.display.copyWith(
                        color: AppColors.ink,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'karen.zapata@empresa.com',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.inkSoft, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    const Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'RUT 14.520.118-2',
                          style: TextStyle(
                            color: AppColors.textFaint,
                            fontSize: 12.5,
                          ),
                        ),
                        _Dot(),
                        Text(
                          'Ficha #SV-2049',
                          style: TextStyle(
                            color: AppColors.textFaint,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildActiveBanner(),
          const SizedBox(height: 12),
          _buildAgreement(),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < _kStats.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _StatTile(stat: _kStats[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// «PACIENTE ACTIVO» con el estado de la libreta clínica a la derecha.
  Widget _buildActiveBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.brandSoft,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: _accentBorder),
      ),
      child: const Row(
        children: [
          Icon(Icons.adjust_rounded, size: 19, color: AppColors.brand),
          SizedBox(width: 9),
          Text(
            'PACIENTE ACTIVO',
            style: TextStyle(
              color: AppColors.brandDark,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Libreta Clínica Al Día',
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.brandDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Convenio corporativo con la píldora del plan.
  Widget _buildAgreement() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softFill,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONVENIO CORPORATIVO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.inkSoft,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'InnovaTech Solutions S.A.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.chipBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'PLAN PRO ACTIVO',
              style: TextStyle(
                color: AppColors.inkSoft,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Red de apoyo y acompañante ---------------------------------------

  Widget _buildSupportNetwork() {
    return _PerfilCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeading(
            title: 'Red de Apoyo y Acompañante',
            icon: Icons.people_outline_rounded,
          ),
          const SizedBox(height: 8),
          Text(
            'Supervisión logística y alertas preventivas bajo tu '
            'consentimiento',
            style: AppText.body.copyWith(
              color: AppColors.inkSoft,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: AppColors.divider),
          const SizedBox(height: 16),
          _buildCompanion(),
          const SizedBox(height: 20),
          const Text(
            'MATRIZ DE PERMISOS Y PROTECCIÓN',
            style: TextStyle(
              color: AppColors.inkSoft,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          const _PermissionRow(
            icon: Icons.error_outline_rounded,
            title: 'Alertas de inasistencia o contingencia (OPER 1)',
            enabled: true,
          ),
          const SizedBox(height: 10),
          const _PermissionRow(
            icon: Icons.calendar_today_outlined,
            title: 'Calendario de próximas sesiones y horarios',
            enabled: true,
          ),
          const SizedBox(height: 10),
          const _PermissionRow(
            icon: Icons.lock_outline_rounded,
            title: 'Notas de terapia, diario íntimo y tests clínicos (OPER 2)',
            enabled: false,
            note: AppText.lockedNotesNotice,
          ),
          const SizedBox(height: 18),
          _WideButton(
            label: 'Configurar Notificaciones del Acompañante',
            icon: Icons.notifications_active_outlined,
            onPressed: _noop,
            background: AppColors.brandSoft,
            foreground: AppColors.brandDark,
            border: _accentBorder,
          ),
          const SizedBox(height: 10),
          const _WideButton(
            label: 'Desvincular Acompañante',
            icon: Icons.person_remove_outlined,
            onPressed: _noop,
            background: Colors.white,
            foreground: AppColors.error,
            border: AppColors.error,
          ),
        ],
      ),
    );
  }

  /// Acompañante vinculado: iniciales, parentesco, teléfono y vinculación.
  Widget _buildCompanion() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softFill,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const _Avatar(initials: 'OF', size: 62),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Oscar Flerez',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.panelHeading.copyWith(
                        color: AppColors.ink,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Padre / Tutor designado',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.inkSoft, fontSize: 14),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      '+56 9 8765 4321',
                      style: TextStyle(color: AppColors.inkSoft, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.brandSoft,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _accentBorder),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, size: 16, color: AppColors.brand),
                  SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'VINCULACIÓN ACTIVA (OPER 1)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.brandDark,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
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

  // --- Gestión y documentación ------------------------------------------

  Widget _buildManagement() {
    return _PerfilCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeading(title: 'Gestión y Documentación'),
          const SizedBox(height: 12),
          for (final item in _kManagement) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
            _ManagementRow(item: item),
          ],
        ],
      ),
    );
  }

  // --- Cierre de sesión y pie -------------------------------------------

  Widget _buildLogout(BuildContext context) {
    return OutlinedButton(
      onPressed: () => _logout(context),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.logout_rounded, size: 20, color: AppColors.inkSoft),
          SizedBox(width: 10),
          Text('Cerrar Sesión'),
        ],
      ),
    );
  }

  /// Aviso punteado centrado y, debajo, la versión del portal.
  Widget _buildFooter() {
    return Column(
      children: [
        CustomPaint(
          painter: const DashedBorderPainter(
            fill: AppColors.canvas,
            stroke: AppColors.border,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Text(
              AppText.profileNotice,
              textAlign: TextAlign.center,
              style: AppText.footer.copyWith(
                color: AppColors.inkSoft,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'MINDJORA • PORTAL DEL PACIENTE • V2.4.1',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textFaint,
            fontSize: 10.5,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }
}

// --- Datos de muestra ------------------------------------------------------

/// Indicadores de la ficha: sesiones del mes, adherencia y fase clínica.
const List<({String label, String value, String caption})> _kStats =
    <({String label, String value, String caption})>[
      (label: 'SESIONES', value: '2 de 4', caption: 'este mes'),
      (label: 'ASISTENCIA', value: '92%', caption: 'adherencia'),
      (label: 'FASE CLÍNICA', value: 'Semana 8', caption: 'Consolidación'),
    ];

/// Accesos de «Gestión y Documentación».
///
/// Los títulos de la captura llegan recortados con puntos suspensivos; el
/// final de cada uno es el más probable, a confirmar con el diseño.
const List<({IconData icon, String title, String subtitle})> _kManagement =
    <({IconData icon, String title, String subtitle})>[
      (
        icon: Icons.description_outlined,
        title: 'Historial de citas y comprobantes de reembolso',
        subtitle: 'Comprobantes autorizados para Isapre y Fonasa',
      ),
      (
        icon: Icons.verified_user_outlined,
        title: 'Consentimiento informado y políticas de privacidad',
        subtitle: AppText.consentSubtitle,
      ),
      (
        icon: Icons.notifications_active_outlined,
        title: 'Canales de notificación (Push, WhatsApp y correo)',
        subtitle: 'Frecuencia y canales para recordatorios de sesión',
      ),
      (
        icon: Icons.lock_outline_rounded,
        title: 'Seguridad y acceso (Autenticación en 2 pasos)',
        subtitle: 'Protección biométrica y 2FA activo',
      ),
    ];

// --- Piezas de la pantalla -------------------------------------------------

/// Tarjeta blanca con borde: bloque base del perfil.
class _PerfilCard extends StatelessWidget {
  const _PerfilCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// Título serif de tarjeta, con icono opcional a la izquierda.
class _CardHeading extends StatelessWidget {
  const _CardHeading({required this.title, this.icon});

  final String title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 22, color: AppColors.brand),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.panelHeading.copyWith(
              color: AppColors.ink,
              fontSize: 20,
            ),
          ),
        ),
      ],
    );
  }
}

/// Botón cuadrado verde con las iniciales del paciente en la cabecera.
class _InitialsButton extends StatelessWidget {
  const _InitialsButton({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Mi perfil',
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.brand,
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        child: Center(
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar con iniciales; `verified` añade la insignia de verificación.
class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.initials,
    required this.size,
    this.verified = false,
  });

  final String initials;
  final double size;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.brandSoft,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: _accentBorder),
      ),
      child: Center(
        child: Text(
          initials,
          style: AppText.wordmark.copyWith(
            color: AppColors.brandDark,
            fontSize: size * 0.32,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
    if (!verified) return box;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: box),
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Punto separador entre el RUT y la ficha.
class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        color: AppColors.dot,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Indicador de la ficha: etiqueta, valor y detalle.
class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat});

  final ({String label, String value, String caption}) stat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.softFill,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.inkSoft,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              stat.value,
              maxLines: 1,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stat.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Fila de la matriz de permisos: habilitada, o bloqueada con su motivo.
class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.enabled,
    this.note,
  });

  final IconData icon;
  final String title;
  final bool enabled;

  /// Motivo del bloqueo; solo lo llevan las filas bloqueadas.
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: enabled ? Colors.white : AppColors.chipBg,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 21,
                color: enabled ? AppColors.inkSoft : AppColors.textFaint,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _StateChip(
                label: enabled ? 'Habilitado' : 'BLOQUEADO',
                enabled: enabled,
              ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 33),
              child: Text(
                note!,
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Etiqueta de estado del permiso: verde si está habilitado, gris si no.
class _StateChip extends StatelessWidget {
  const _StateChip({required this.label, required this.enabled});

  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: enabled ? AppColors.brandSoft : AppColors.border,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: enabled ? _accentBorder : AppColors.dot),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: enabled ? AppColors.brandDark : AppColors.inkSoft,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: enabled ? 0 : 0.4,
        ),
      ),
    );
  }
}

/// Botón ancho con titular serif. A diferencia de [SoftButton], deja que el
/// texto pase a dos líneas: «Configurar Notificaciones del Acompañante» no
/// cabe en una en pantallas estrechas.
class _WideButton extends StatelessWidget {
  const _WideButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        side: BorderSide(color: border, width: 1.2),
        minimumSize: const Size.fromHeight(54),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppText.displayFont,
                color: foreground,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Acceso de «Gestión y Documentación»: icono, título, detalle y flecha.
class _ManagementRow extends StatelessWidget {
  const _ManagementRow({required this.item});

  final ({IconData icon, String title, String subtitle}) item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _noop,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Icon(item.icon, size: 22, color: AppColors.inkSoft),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppColors.inkSoft,
            ),
          ],
        ),
      ),
    );
  }
}
