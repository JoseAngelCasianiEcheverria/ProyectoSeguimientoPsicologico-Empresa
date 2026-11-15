/// Avatar del contrato.
///
/// Las rutas de imagen del export estan rotas, asi que el respaldo documentado
/// son las iniciales del nombre. Si hay URL y falla la carga, se vuelve a las
/// iniciales en vez de dejar un hueco.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/core/iniciales.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.name,
    this.imageUrl,
    this.size = 40,
    this.online = false,
  });

  final String? name;
  final String? imageUrl;
  final double size;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final inicial = Text(
      iniciales(name),
      style: AppTypography.h4.copyWith(
        color: AppColors.brand,
        fontSize: size * 0.36,
      ),
    );
    final fallback = Center(child: inicial);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            width: size,
            height: size,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.backgroundSoft2,
              boxShadow: AppShadows.avatar,
            ),
            child: imageUrl == null
                ? fallback
                : Image.network(
                    imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                  ),
          ),
          if (online)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.28,
                height: size * 0.28,
                decoration: BoxDecoration(
                  color: AppSemanticColors.successFg,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.backgroundAlt, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
