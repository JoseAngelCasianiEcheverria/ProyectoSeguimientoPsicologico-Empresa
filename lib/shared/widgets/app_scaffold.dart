/// Armazon de pantalla del contrato.
///
/// Fija el fondo de pagina y permite encabezado y barra inferior sin repetir
/// el `Scaffold` en cada vista. El cuerpo debe ser desplazable por la vista:
/// el export de Figma trae alturas de hasta 2100 dp y en Flutter eso es
/// `CustomScrollView`, nunca una altura fija.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.body,
    super.key,
    this.header,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final Widget? header;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Column(
        children: <Widget>[
          ?header,
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
    );
  }
}
