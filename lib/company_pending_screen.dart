import 'package:flutter/material.dart';

import 'company_shared.dart';

/// Pantalla de espera para una empresa registrada pero aun no aprobada.
/// Si `motivo` no es nulo, la empresa fue rechazada y se muestra ese motivo.
class CompanyPendingScreen extends StatelessWidget {
  const CompanyPendingScreen({super.key, this.motivo, this.onLogout});

  final String? motivo;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final rechazada = motivo != null && motivo!.isNotEmpty;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F2),
      appBar: AppBar(
        key: const Key('companyPendingAppBar'),
        backgroundColor: const Color(0xFFF4F5F2),
        foregroundColor: const Color(0xFF24313A),
        title: const Text('Mindjora | Portal empresa'),
        actions: [
          if (onLogout != null)
            IconButton(
              key: const Key('companyPendingLogout'),
              tooltip: 'Cerrar sesión',
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: CompanyCard(
              child: Column(
                key: const Key('companyPendingCard'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    rechazada ? Icons.block_outlined : Icons.hourglass_top_rounded,
                    size: 42,
                    color: const Color(0xFF2F5D4E),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    rechazada ? 'Empresa rechazada' : 'Registro pendiente',
                    key: const Key('companyPendingTitle'),
                    style: const TextStyle(
                      color: Color(0xFF24313A),
                      fontFamily: 'serif',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    rechazada
                        ? 'Tu registro no fue aprobado.'
                        : 'Tu registro está pendiente de aprobación por un '
                            'administrador. Podrás entrar al panel cuando sea '
                            'aprobado.',
                    style: const TextStyle(
                      color: Color(0xFF5D6A72),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  if (rechazada) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Motivo: $motivo',
                      key: const Key('companyPendingReason'),
                      style: const TextStyle(
                        color: Color(0xFF24313A),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
