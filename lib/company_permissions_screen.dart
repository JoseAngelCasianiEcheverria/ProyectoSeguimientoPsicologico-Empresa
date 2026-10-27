import 'package:flutter/material.dart';
import 'package:mindjora_clinica/company_shared.dart';

// Paleta tomada del diseño de Figma (misma que las otras pantallas de empresa).
const _ink = Color(0xFF24313A);
const _muted = Color(0xFF5D6A72);
const _green = Color(0xFF2F5D4E);
const _page = Color(0xFFF4F5F2);
const _line = Color(0xFFD3D8D1);
const _soft = Color(0xFFEEF0EC);

// Colores de los permisos bloqueados (rojizo suave, como en el diseño).
const _danger = Color(0xFF8C5A4A);
const _dangerBg = Color(0xFFF8ECE8);
const _dangerLine = Color(0xFFE8CFC7);

// Cómo se muestra cada permiso:
// - allowed: permitido (casilla marcada)
// - blocked: bloqueado por diseño (símbolo de prohibido)
// - locked: reservado por ley o criterio clínico (candado)
// - toggle: el administrador lo puede activar o desactivar
enum _Access { allowed, blocked, locked, toggle }

class _Permission {
  const _Permission({
    required this.title,
    required this.detail,
    required this.access,
    this.toggleId,
  });

  final String title;
  final String detail;
  final _Access access;
  final String? toggleId; // identifica el interruptor en el estado
}

class _Actor {
  const _Actor({
    required this.name,
    required this.subtitle,
    required this.tag,
    required this.permissions,
    this.initials,
    this.icon,
  });

  final String name;
  final String subtitle;
  final String tag;
  final List<_Permission> permissions;
  final String? initials; // avatar con iniciales (personas)
  final IconData? icon; // o un ícono (empresa, acompañante)
}

// Matriz de ejemplo tomada del diseño. Cuando exista el backend de
// gobernanza, esta lista vendrá del servidor.
const _actors = [
  _Actor(
    name: 'Empresa / RRHH',
    subtitle: 'InnovTech Solutions S.A.',
    tag: 'ADMIN B2B',
    icon: Icons.apartment,
    permissions: [
      _Permission(
        title: 'Horas consumidas y métricas macro',
        detail: 'Lectura permitida agregada (OPER 1)',
        access: _Access.allowed,
      ),
      _Permission(
        title: 'Padrón de psicólogos y facturación',
        detail: 'Lectura y liquidación mensual',
        access: _Access.allowed,
      ),
      _Permission(
        title: 'Diagnósticos y test individuales',
        detail: 'Bloqueado por Secreto Médico',
        access: _Access.blocked,
      ),
      _Permission(
        title: 'Notas clínicas y transcripción de voz',
        detail: 'Inaccesible por Diseño',
        access: _Access.blocked,
      ),
    ],
  ),
  _Actor(
    name: 'Dra. Camila Rivas',
    subtitle: 'Psicóloga Clínica • Reg. Sanitario N° 48921',
    tag: 'ESPECIALISTA',
    initials: 'CR',
    permissions: [
      _Permission(
        title: 'Agenda clínica y disponibilidad',
        detail: 'Edición bidireccional (OPER 1)',
        access: _Access.allowed,
      ),
      _Permission(
        title: 'Batería psicométrica & notas SOAP',
        detail: 'Control total terapéutico (OPER 2)',
        access: _Access.allowed,
      ),
      _Permission(
        title: 'Copiloto Mindjora AI (Hipótesis & Resumen)',
        detail: 'Aprobación humana requerida (OPER 2)',
        access: _Access.allowed,
      ),
      _Permission(
        title: 'Datos corporativos de InnovTech S.A.',
        detail: 'Solo valor sesión pactado (OPER 1)',
        access: _Access.allowed,
      ),
    ],
  ),
  _Actor(
    name: 'Karen Lucia Zapata Castaño',
    subtitle: 'Paciente Titular • Consentimiento Válido',
    tag: 'TITULAR',
    initials: 'KZ',
    permissions: [
      _Permission(
        title: 'Check-in diario, tareas y diario emocional',
        detail: 'Acceso y edición directa del paciente',
        access: _Access.allowed,
      ),
      _Permission(
        title: 'Historial de citas y comprobantes',
        detail: 'Visualización completa',
        access: _Access.allowed,
      ),
      _Permission(
        title: 'Notas clínicas internas del terapeuta',
        detail: 'Reservado por criterio técnico terapéutico',
        access: _Access.locked,
      ),
    ],
  ),
  _Actor(
    name: 'Oscar Flerez',
    subtitle: 'Acompañante Vinculado (Padre)',
    tag: 'RED APOYO',
    icon: Icons.family_restroom_outlined,
    permissions: [
      _Permission(
        title: 'Alertas de riesgo y contingencia',
        detail: 'Avisar si hay inasistencia o botón auxilio (OPER 1)',
        access: _Access.toggle,
        toggleId: 'alerts',
      ),
      _Permission(
        title: 'Calendario de próximas consultas',
        detail: 'Visualizar fecha y hora de sesión (OPER 1)',
        access: _Access.toggle,
        toggleId: 'calendar',
      ),
      _Permission(
        title: 'Historial clínico y expediente confidencial',
        detail: 'Inmutable: Restringido por Ley (OPER 2)',
        access: _Access.locked,
      ),
    ],
  ),
];

/// Pantalla 4 del portal de empresa: "Matriz Dinámica de Permisos".
///
/// Muestra qué puede ver cada actor. Solo los permisos del acompañante se
/// pueden activar o desactivar; los demás están fijados por ley o por diseño.
class CompanyPermissionsScreen extends StatefulWidget {
  const CompanyPermissionsScreen({super.key});

  @override
  State<CompanyPermissionsScreen> createState() =>
      _CompanyPermissionsScreenState();
}

class _CompanyPermissionsScreenState extends State<CompanyPermissionsScreen> {
  // Estado de los interruptores editables (por defecto, activados).
  final Map<String, bool> _toggles = {'alerts': true, 'calendar': true};

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _ink,
        ),
      );
  }

  void _save() {
    // TODO(backend): enviar la matriz al servicio de gobernanza y auditoría.
    _showNotice(
      'Matriz guardada en este dispositivo. Para propagarla y registrarla en '
      'la auditoría falta conectar el servicio de gobernanza.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 16 : 40,
                vertical: 12,
              ),
              child: Center(
                // En web/tablet el contenido no se estira más de 640 px.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 16),
                      const Text(
                        'Matriz Dinámica de Permisos',
                        style: TextStyle(
                          color: _ink,
                          fontFamily: 'serif',
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Control granular interconectado entre Empresa, '
                        'Especialista, Paciente y Acompañante con separación '
                        'criptográfica inmutable entre telemetría operativa y '
                        'secreto médico profesional.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildEncryptionCard(),
                      const SizedBox(height: 22),
                      _buildLevels(),
                      const SizedBox(height: 22),
                      _buildActors(),
                      const SizedBox(height: 18),
                      const _AuditNotice(),
                      const SizedBox(height: 14),
                      _buildActions(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Botón de volver al panel y etiqueta "RBAC & GOBERNANZA CLÍNICA ESTRICTA".
  Widget _buildTopBar() {
    return Row(
      children: [
        IconButton.outlined(
          tooltip: 'Volver al panel',
          onPressed: () {
            if (Navigator.of(context).canPop()) Navigator.of(context).pop();
          },
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          style: IconButton.styleFrom(
            foregroundColor: _ink,
            side: const BorderSide(color: _line),
          ),
        ),
        const SizedBox(width: 10),
        const Flexible(
          child: CompanyTag(strong: true, 
            label: 'RBAC & GOBERNANZA CLÍNICA ESTRICTA',
            icon: Icons.shield_outlined,
            color: _green,
          ),
        ),
      ],
    );
  }

  // Tarjeta "Cifrado de Extremo a Extremo Activo".
  Widget _buildEncryptionCard() {
    return CompanyCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _soft,
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Icon(Icons.lock_outline_rounded, color: _green),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_outlined, size: 16, color: _green),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Cifrado de Extremo a Extremo Activo',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  'Cumplimiento Ley 20.584, HIPAA Safe Harbor & GDPR Health '
                  'Data.',
                  style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // "Niveles de Segregación Operativa": OPER 1 y OPER 2.
  Widget _buildLevels() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.layers_outlined, size: 20, color: _green),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Niveles de Segregación Operativa',
                style: TextStyle(
                  color: _ink,
                  fontFamily: 'serif',
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: 8),
            CompanyTag(strong: true, label: 'NORMA TÉCNICA N° 4'),
          ],
        ),
        SizedBox(height: 12),
        _LevelCard(
          code: 'OPER 1',
          title: 'Asistencia & Gobernanza Administrativa',
          icon: Icons.calendar_month_outlined,
          description:
              'Lectura de confirmación de citas, métricas de consumo '
              'agregado para RRHH, alertas operativas tempranas y '
              'trazabilidad logística sin comprometer la intimidad del '
              'paciente.',
        ),
        SizedBox(height: 10),
        _LevelCard(
          code: 'OPER 2',
          title: 'Expediente Clínico Reservado',
          icon: Icons.medical_services_outlined,
          description:
              'Acceso exclusivo para terapeutas habilitados: evolución '
              'psicométrica sensible (PHQ-9/GAD-7), notas SOAP, copiloto '
              'Mindjora AI y grabaciones cifradas. Protegido bajo Secreto '
              'Profesional.',
        ),
      ],
    );
  }

  // "Actores & Privilegios Dinámicos": una tarjeta por actor.
  Widget _buildActors() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.hub_outlined, size: 20, color: _green),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Actores & Privilegios Dinámicos',
                style: TextStyle(
                  color: _ink,
                  fontFamily: 'serif',
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: 8),
            CompanyTag(strong: true, label: '4 Roles Configurados'),
          ],
        ),
        const SizedBox(height: 12),
        for (final actor in _actors) ...[
          _ActorCard(
            actor: actor,
            toggles: _toggles,
            onToggle: (id, value) => setState(() => _toggles[id] = value),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            key: const Key('saveMatrixButton'),
            onPressed: _save,
            icon: const Icon(Icons.fact_check_outlined, size: 18),
            label: const Text('Guardar y Propagar Matriz de Gobernanza'),
            style: FilledButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            key: const Key('downloadCertificateButton'),
            onPressed: () => _showNotice(
              'El certificado de cumplimiento HIPAA/GDPR se podrá descargar '
              'al conectar el servicio de auditoría.',
            ),
            icon: const Icon(Icons.workspace_premium_outlined, size: 18),
            label: const Text(
              'Descargar Certificado de Cumplimiento HIPAA/GDPR',
              textAlign: TextAlign.center,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _soft,
              foregroundColor: _ink,
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets pequeños de esta pantalla
// ---------------------------------------------------------------------------

// Tarjeta de un nivel de segregación (OPER 1 / OPER 2).
class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.code,
    required this.title,
    required this.icon,
    required this.description,
  });

  final String code;
  final String title;
  final IconData icon;
  final String description;

  @override
  Widget build(BuildContext context) {
    return CompanyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyTag(strong: true, label: code),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 20, color: _green),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}

// Tarjeta de un actor con su lista de permisos.
class _ActorCard extends StatelessWidget {
  const _ActorCard({
    required this.actor,
    required this.toggles,
    required this.onToggle,
  });

  final _Actor actor;
  final Map<String, bool> toggles;
  final void Function(String id, bool value) onToggle;

  @override
  Widget build(BuildContext context) {
    return CompanyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar con iniciales o ícono, según el actor.
              actor.initials != null
                  ? CircleAvatar(
                      radius: 18,
                      backgroundColor: _soft,
                      child: Text(
                        actor.initials!,
                        style: const TextStyle(
                          color: _green,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _soft,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Icon(actor.icon, size: 19, color: _ink),
                    ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actor.name,
                      style: const TextStyle(
                        color: _ink,
                        fontFamily: 'serif',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      actor.subtitle,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CompanyTag(strong: true, label: actor.tag),
            ],
          ),
          const Divider(height: 22, color: _line),
          for (final permission in actor.permissions) ...[
            _PermissionRow(
              permission: permission,
              value: toggles[permission.toggleId] ?? false,
              onChanged: permission.toggleId == null
                  ? null
                  : (value) => onToggle(permission.toggleId!, value),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

// Una fila de permiso: título, detalle y el control a la derecha.
class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.permission,
    required this.value,
    required this.onChanged,
  });

  final _Permission permission;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final restricted = permission.access == _Access.blocked ||
        permission.access == _Access.locked;

    // Control de la derecha según el tipo de acceso.
    Widget trailing;
    switch (permission.access) {
      case _Access.allowed:
        trailing = const _StatusBox(icon: Icons.check_rounded, color: _ink);
      case _Access.blocked:
        trailing = const _StatusBox(
          icon: Icons.block_rounded,
          color: _danger,
          background: Color(0xFFF1DAD3),
        );
      case _Access.locked:
        trailing = const _StatusBox(
          icon: Icons.lock_outline_rounded,
          color: _danger,
          background: Color(0xFFF1DAD3),
        );
      case _Access.toggle:
        trailing = Switch(
          key: Key('switch-${permission.toggleId}'),
          value: value,
          onChanged: onChanged,
          activeTrackColor: _green,
        );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: restricted ? _dangerBg : Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: restricted ? _dangerLine : _line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  permission.title,
                  style: TextStyle(
                    color: restricted ? _danger : _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (restricted) ...[
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          size: 11,
                          color: _danger,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        permission.detail,
                        style: TextStyle(
                          color: restricted ? _danger : _muted,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

// Cuadrito con ícono (casilla marcada, prohibido o candado).
class _StatusBox extends StatelessWidget {
  const _StatusBox({
    required this.icon,
    required this.color,
    this.background = _soft,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

// Aviso "Trazabilidad Criptográfica Inmutable" con borde punteado.
class _AuditNotice extends StatelessWidget {
  const _AuditNotice();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const CompanyDashedBorderPainter(color: _line),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _soft,
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(Icons.fingerprint, size: 20, color: _green),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Trazabilidad Criptográfica Inmutable',
                    style: TextStyle(
                      color: _ink,
                      fontFamily: 'serif',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.45,
                      ),
                      children: [
                        TextSpan(text: 'Última auditoría de permisos: '),
                        TextSpan(
                          text: 'Hoy 14:20 hrs',
                          style: TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(text: ' por '),
                        TextSpan(
                          text: 'Oficial de Privacidad Mindjora',
                          style: TextStyle(color: _green),
                        ),
                        TextSpan(text: ' (Hash SHA-256 verificado).'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

