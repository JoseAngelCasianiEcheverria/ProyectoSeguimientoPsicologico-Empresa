import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/shared/widgets/app_avatar.dart';
import 'package:mindjora_clinica/shared/widgets/app_badge.dart';
import 'package:mindjora_clinica/shared/widgets/app_charts.dart';
import 'package:mindjora_clinica/shared/widgets/app_controls.dart';
import 'package:mindjora_clinica/shared/widgets/app_header.dart';
import 'package:mindjora_clinica/shared/widgets/app_list_tile.dart';
import 'package:mindjora_clinica/shared/widgets/app_modal.dart';
import 'package:mindjora_clinica/shared/widgets/app_scaffold.dart';
import 'package:mindjora_clinica/shared/widgets/app_select.dart';
import 'package:mindjora_clinica/shared/widgets/app_toast.dart';
import 'package:mindjora_clinica/shared/widgets/loading_state.dart';

/// Verifica la estructura de los componentes que completan el sistema de
/// diseno. No mide pixeles: eso lo fija `theme/tokens.dart`.
void main() {
  Future<void> montar(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  testWidgets('AppHeader muestra titulo y contenido inferior', (tester) async {
    await montar(
      tester,
      const AppHeader(
        title: 'Agenda de Hoy',
        bottom: Text('3 pacientes'),
      ),
    );

    expect(find.text('Agenda de Hoy'), findsOneWidget);
    expect(find.text('3 pacientes'), findsOneWidget);
  });

  testWidgets('AppScaffold compone encabezado y cuerpo', (tester) async {
    await montar(
      tester,
      const AppScaffold(
        header: AppHeader(title: 'Panel'),
        body: Text('Contenido'),
      ),
    );

    expect(find.text('Panel'), findsOneWidget);
    expect(find.text('Contenido'), findsOneWidget);
  });

  testWidgets('AppBadge usa el tono y la forma pedidos', (tester) async {
    await montar(
      tester,
      const AppBadge('ALTA', tone: AppBadgeTone.critical, pill: true),
    );

    expect(find.text('ALTA'), findsOneWidget);
  });

  testWidgets('AppAvatar cae en las iniciales', (tester) async {
    await montar(tester, const AppAvatar(name: 'Karen Zapata', size: 48));

    expect(find.text('KZ'), findsOneWidget);
  });

  testWidgets('AppListTile muestra titulo, subtitulo y responde al toque', (
    tester,
  ) async {
    var tocado = false;
    await montar(
      tester,
      AppListTile(
        title: 'Jaider Mercado',
        subtitle: 'Seguimiento ansiedad',
        onTap: () => tocado = true,
      ),
    );

    expect(find.text('Jaider Mercado'), findsOneWidget);
    expect(find.text('Seguimiento ansiedad'), findsOneWidget);
    await tester.tap(find.text('Jaider Mercado'));
    expect(tocado, isTrue);
  });

  testWidgets('AppBarChart dibuja una barra por valor y sus etiquetas', (
    tester,
  ) async {
    await montar(
      tester,
      AppBarChart(
        values: const <double>[0.4, 0.7, 1],
        labels: const <String>['L', 'M', 'X'],
      ),
    );

    expect(find.text('L'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppDonutChart tolera una serie vacia', (tester) async {
    await montar(
      tester,
      const AppDonutChart(values: <double>[]),
    );

    expect(find.byType(AppDonutChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppLoadingState muestra el mensaje', (tester) async {
    await montar(tester, const AppLoadingState(message: 'Cargando agenda...'));

    expect(find.text('Cargando agenda...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('AppRadio avisa cuando se elige', (tester) async {
    var elegido = false;
    await montar(
      tester,
      AppRadio(
        selected: false,
        label: 'Particular',
        onChanged: () => elegido = true,
      ),
    );

    await tester.tap(find.text('Particular'));
    expect(elegido, isTrue);
  });

  testWidgets('AppCheck alterna el valor', (tester) async {
    var valor = false;
    await montar(
      tester,
      StatefulBuilder(
        builder: (context, setState) => AppCheck(
          value: valor,
          label: 'Acepto',
          onChanged: (nuevo) => setState(() => valor = nuevo),
        ),
      ),
    );

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.tap(find.text('Acepto'));
    await tester.pump();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  testWidgets('AppSelect devuelve la opcion elegida', (tester) async {
    int? elegido;
    await montar(
      tester,
      AppSelect<int>(
        label: 'Duracion',
        value: 1,
        options: const <AppSelectOption<int>>[
          AppSelectOption<int>(value: 1, label: '30 min'),
          AppSelectOption<int>(value: 2, label: '50 min'),
        ],
        onChanged: (nuevo) => elegido = nuevo,
      ),
    );

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50 min').last);
    await tester.pumpAndSettle();
    expect(elegido, 2);
  });

  testWidgets('showAppModal abre y devuelve el resultado', (tester) async {
    int? resultado;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                resultado = await showAppModal<int>(
                  context: context,
                  title: 'Confirmar',
                  child: const Text('Se cancelara la cita.'),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(7),
                      child: const Text('Aceptar'),
                    ),
                  ],
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmar'), findsOneWidget);
    expect(find.text('Se cancelara la cita.'), findsOneWidget);

    await tester.tap(find.text('Aceptar'));
    await tester.pumpAndSettle();
    expect(resultado, 7);
  });

  testWidgets('showAppToast anuncia el mensaje', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppToast(
                context,
                'Alerta descartada.',
                tone: AppToastTone.success,
              ),
              child: const Text('Avisar'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Avisar'));
    await tester.pump();
    expect(find.text('Alerta descartada.'), findsOneWidget);
  });
}
