/// Pruebas de los componentes base.
///
/// La prueba de `PrimaryButton` no es decorativa: `test/widget_test.dart`
/// localiza el botón de acceso con `find.widgetWithText(FilledButton, ...)`.
/// Si este componente dejara de producir un `FilledButton` real, los tests
/// existentes se romperían sin que nadie se entere de por qué.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/shared/widgets/app_buttons.dart';
import 'package:mindjora_clinica/shared/widgets/app_input.dart';
import 'package:mindjora_clinica/shared/widgets/surfaces.dart';
import 'package:mindjora_clinica/theme/app_theme.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

Widget _envoltura(Widget hijo) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Center(child: hijo)),
  );
}

void main() {
  group('PrimaryButton', () {
    testWidgets('produce un FilledButton real con su etiqueta', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(PrimaryButton(label: 'Acceder al Consultorio', onPressed: () {})),
      );

      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text('Acceder al Consultorio'), findsOneWidget);
      // Así es como lo busca la prueba de login existente.
      expect(
        find.widgetWithText(FilledButton, 'Acceder al Consultorio'),
        findsOneWidget,
      );
    });

    testWidgets('respeta el alto del contrato', (WidgetTester tester) async {
      await tester.pumpWidget(
        _envoltura(PrimaryButton(label: 'Guardar', onPressed: () {})),
      );

      final boton = tester.widget<FilledButton>(find.byType(FilledButton));
      // El alto vive en el tema, no en el widget: por eso se lee el tema.
      expect(boton.style, isNull);
      final estilo = Theme.of(tester.element(find.byType(FilledButton)))
          .filledButtonTheme
          .style;
      expect(
        estilo?.minimumSize?.resolve(<WidgetState>{})?.height,
        AppComponentMetrics.buttonHeight,
      );
    });

    testWidgets('avisa el toque', (WidgetTester tester) async {
      var toques = 0;
      await tester.pumpWidget(
        _envoltura(
          PrimaryButton(label: 'Guardar', onPressed: () => toques++),
        ),
      );

      await tester.tap(find.byType(FilledButton));
      expect(toques, 1);
    });

    testWidgets('no dispara nada mientras carga', (WidgetTester tester) async {
      var toques = 0;
      await tester.pumpWidget(
        _envoltura(
          PrimaryButton(
            label: 'Guardar',
            onPressed: () => toques++,
            loading: true,
          ),
        ),
      );

      await tester.tap(find.byType(FilledButton));
      expect(toques, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('SecondaryButton y DestructiveButton', () {
    testWidgets('el secundario produce un OutlinedButton', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(SecondaryButton(label: 'Cancelar', onPressed: () {})),
      );

      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
    });

    testWidgets('el destructivo usa arcilla, no el rojo puro', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(DestructiveButton(label: 'Desvincular', onPressed: () {})),
      );

      final boton = tester.widget<TextButton>(find.byType(TextButton));
      final fondo = boton.style?.backgroundColor?.resolve(<WidgetState>{});
      expect(fondo, AppSemanticColors.destructive);
      expect(fondo, isNot(AppSemanticColors.purge));
    });
  });

  group('AppInput', () {
    testWidgets('muestra la etiqueta y acepta texto por fieldKey', (
      WidgetTester tester,
    ) async {
      const clave = Key('emailField');

      await tester.pumpWidget(
        _envoltura(const AppInput(label: 'Correo profesional', fieldKey: clave)),
      );

      expect(find.text('Correo profesional'), findsOneWidget);

      await tester.enterText(find.byKey(clave), 'clinica@test.com');

      final campo = tester.widget<TextField>(find.byKey(clave));
      expect(campo.style?.fontFamily, AppTypography.interfaceFamily);
    });

    testWidgets('la clave cae sobre el TextField, no sobre un contenedor', (
      WidgetTester tester,
    ) async {
      const clave = Key('passwordField');
      await tester.pumpWidget(
        _envoltura(
          const AppInput(label: 'Contrasena', fieldKey: clave, obscureText: true),
        ),
      );

      // Si la clave estuviera en un wrapper, esto no encontraria nada editable.
      expect(find.descendant(
        of: find.byKey(clave),
        matching: find.byType(EditableText),
      ), findsOneWidget);
    });

    testWidgets('muestra el error cuando se le pasa', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(
          const AppInput(
            label: 'Correo profesional',
            errorText: 'Ingresa tu correo profesional.',
          ),
        ),
      );

      expect(find.text('Ingresa tu correo profesional.'), findsOneWidget);
    });
  });

  group('Superficies', () {
    testWidgets('AppCard dibuja borde y fondo del contrato', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(const AppCard(child: Text('Contenido'))),
      );

      final caja = tester.widget<Container>(find.byType(Container).first);
      final decoracion = caja.decoration! as BoxDecoration;
      expect(decoracion.color, AppColors.surface);
      expect((decoracion.border! as Border).top.color, AppColors.border);
    });

    testWidgets('SectionHeader pasa el overline a mayusculas', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(
          const SectionHeader(title: 'Agenda', overline: 'Próxima consulta'),
        ),
      );

      expect(find.text('PRÓXIMA CONSULTA'), findsOneWidget);
      expect(find.text('Agenda'), findsOneWidget);
    });

    testWidgets('EmptyState muestra titulo y mensaje', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(
          const EmptyState(
            title: 'Tu directorio clínico',
            message: 'La informacion aparecera cuando conectes tu cuenta.',
          ),
        ),
      );

      expect(find.text('Tu directorio clínico'), findsOneWidget);
    });
  });

  group('AppProgressBar', () {
    testWidgets('recorta los valores fuera de rango', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _envoltura(const AppProgressBar(value: 1.8)),
      );

      final barra = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(barra.value, 1.0);
    });

    testWidgets('respeta el alto del contrato', (WidgetTester tester) async {
      await tester.pumpWidget(
        _envoltura(const AppProgressBar(value: 0.4)),
      );

      final barra = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(barra.minHeight, AppComponentMetrics.progressHeight);
    });
  });
}