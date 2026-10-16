/// Ata `lib/theme/tokens.dart` al contrato real `design/design_tokens.json`.
///
/// No basta con comprobar que un color "parece" correcto: este test lee el
/// JSON y compara. Si alguien edita cualquiera de los dos lados, falla.
///
/// Es el guardián del acuerdo entre Figma, el contrato y el código.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

Map<String, dynamic> _cargarContrato() {
  final archivo = File('design/design_tokens.json');
  expect(
    archivo.existsSync(),
    isTrue,
    reason: 'No se encontró design/design_tokens.json. El contrato no se movió.',
  );
  final crudo = jsonDecode(archivo.readAsStringSync()) as Map<String, dynamic>;
  return crudo;
}

Color _color(dynamic valor) {
  final hex = (valor as String).replaceFirst('#', '').toUpperCase();
  return Color(int.parse('FF$hex', radix: 16));
}

void main() {
  late Map<String, dynamic> contrato;

  setUpAll(() {
    contrato = _cargarContrato();
  });

  group('Colores base', () {
    test('coinciden con el contrato', () {
      final c = contrato['color'] as Map<String, dynamic>;
      expect(AppColors.surface, _color(c['surface']));
      expect(AppColors.background, _color(c['background']));
      expect(AppColors.backgroundAlt, _color(c['background_alt']));
      expect(AppColors.brand, _color(c['brand']));
      expect(AppColors.brandDark, _color(c['brand_dark']));
      expect(AppColors.inkBlue, _color(c['ink_blue']));
      expect(AppColors.border, _color(c['border']));
      expect(AppColors.borderDisabled, _color(c['border_disabled']));
      expect(AppColors.backgroundSoft, _color(c['background_soft']));
      expect(AppColors.backgroundSoft2, _color(c['background_soft_2']));
    });

    test('las listas de texto conservan el orden del contrato', () {
      final c = contrato['color'] as Map<String, dynamic>;
      final primarios = (c['text_primary'] as List<dynamic>).cast<String>();
      final secundarios = (c['text_secondary'] as List<dynamic>).cast<String>();
      final placeholders = (c['text_placeholder'] as List<dynamic>).cast<String>();

      expect(AppColors.textPrimary, _color(primarios[0]));
      expect(AppColors.textStrong, _color(primarios[1]));
      expect(AppColors.textSecondary, _color(secundarios[0]));
      expect(AppColors.textSecondaryAlt, _color(secundarios[1]));
      expect(AppColors.textSecondaryAlt2, _color(secundarios[2]));
      expect(AppColors.textPlaceholder, _color(placeholders[0]));
      expect(AppColors.textPlaceholderAlt, _color(placeholders[1]));
    });
  });

  group('Colores semánticos', () {
    test('incluyen el rojo único del sistema', () {
      final s = contrato['color_semantic'] as Map<String, dynamic>;
      final purge = s['purge'] as Map<String, dynamic>;
      expect(AppSemanticColors.purge, _color(purge['fg']));
    });

    test('las series de gráfica conservan su orden', () {
      final s = contrato['color_semantic'] as Map<String, dynamic>;
      final primaria = (s['chart_primary'] as List<dynamic>).cast<String>();
      final secundaria = (s['chart_secondary'] as List<dynamic>).cast<String>();

      expect(AppSemanticColors.chartPrimary, primaria.map(_color).toList());
      expect(AppSemanticColors.chartSecondary, secundaria.map(_color).toList());
    });
  });

  group('Escala tipográfica', () {
    test('cada rol tiene el tamaño y el interlineado del contrato', () {
      final escala = ((contrato['typography'] as Map<String, dynamic>)['scale']
              as List<dynamic>)
          .cast<Map<String, dynamic>>();

      final estilos = <String, TextStyle>{
        'display': AppTypography.display,
        'h1': AppTypography.h1,
        'h2': AppTypography.h2,
        'h3': AppTypography.h3,
        'h4': AppTypography.h4,
        'body_lg': AppTypography.bodyLg,
        'body': AppTypography.body,
        'caption': AppTypography.caption,
        'micro': AppTypography.micro,
        'overline': AppTypography.overline,
      };

      expect(escala.length, estilos.length);

      for (final paso in escala) {
        final rol = paso['role'] as String;
        final estilo = estilos[rol];
        expect(estilo, isNotNull, reason: 'Rol sin estilo: $rol');

        final size = (paso['size'] as num).toDouble();
        final lineHeight = (paso['line_height'] as num).toDouble();

        expect(estilo!.fontSize, size, reason: 'Tamaño de $rol');
        // `height` en Flutter es un factor respecto del tamaño de fuente.
        expect(estilo.height, closeTo(lineHeight / size, 0.001),
            reason: 'Interlineado de $rol');
        expect(
          estilo.fontWeight,
          paso['weight'] == '600' ? FontWeight.w600 : FontWeight.w400,
          reason: 'Peso de $rol',
        );
        expect(estilo.fontFamily, paso['font'], reason: 'Familia de $rol');
      }
    });

    test('solo hay dos familias declaradas', () {
      final t = contrato['typography'] as Map<String, dynamic>;
      expect(
        t['families_allowed'],
        <String>[AppTypography.displayFamily, AppTypography.interfaceFamily],
      );
    });
  });

  group('Radios y medidas', () {
    test('los radios coinciden', () {
      final r = contrato['radii'] as Map<String, dynamic>;
      expect(AppRadii.pill, (r['pill'] as num).toDouble());
      expect(AppRadii.chip, (r['chip'] as num).toDouble());
      expect(AppRadii.standard, (r['default'] as num).toDouble());
      expect(AppRadii.full, (r['full'] as num).toDouble());
    });

    test('las medidas de componente coinciden', () {
      final c = contrato['components'] as Map<String, dynamic>;
      final boton = c['button_primary'] as Map<String, dynamic>;
      final input = c['input'] as Map<String, dynamic>;
      final toggle = c['toggle'] as Map<String, dynamic>;
      final radio = c['radio'] as Map<String, dynamic>;
      final barra = c['progress_bar'] as Map<String, dynamic>;

      expect(AppComponentMetrics.buttonHeight, (boton['height'] as num).toDouble());
      expect(AppComponentMetrics.inputHeight, (input['height'] as num).toDouble());
      expect(AppSpacing.inputPaddingH, (input['padding_h'] as num).toDouble());
      expect(AppComponentMetrics.toggleWidth, (toggle['width'] as num).toDouble());
      expect(AppComponentMetrics.toggleHeight, (toggle['height'] as num).toDouble());
      expect(AppComponentMetrics.toggleThumbInset, (toggle['thumb_inset'] as num).toDouble());
      expect(AppComponentMetrics.radioSize, (radio['size'] as num).toDouble());
      expect(AppComponentMetrics.radioBorderWidth, (radio['border_width'] as num).toDouble());
      expect(AppComponentMetrics.progressHeight, (barra['height'] as num).toDouble());
    });
  });

  group('Layout', () {
    test('el ancho base es el del contrato, no uno inventado', () {
      final l = contrato['layout'] as Map<String, dynamic>;
      expect(AppLayout.baseWidth, (l['ancho_base_dp'] as num).toDouble());
    });
  });
}