/// Barra de navegación inferior del contrato.
///
/// Cuatro destinos, alto entre 56 y 95 y sombra superior (`bottom_nav` en
/// `design/design_tokens.json`). El color y la tipografía salen de
/// `NavigationBarThemeData` en `AppTheme`; aquí solo va la estructura.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class BottomNavItem {
  const BottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.key,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Key? key;
}

class BottomNav extends StatelessWidget {
  const BottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
  }) : assert(
          items.length == AppComponentMetrics.bottomNavItems,
          'El contrato define exactamente 4 destinos.',
        );

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<BottomNavItem> items;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.bottomNav,
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: [
          for (final item in items)
            NavigationDestination(
              key: item.key,
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
