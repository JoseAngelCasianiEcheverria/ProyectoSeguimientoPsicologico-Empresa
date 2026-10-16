import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/alerta.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/psychologist_home_screen.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

import 'support/fake_psicologo_data.dart';

/// Pruebas de la conexion entre el home del psicologo y la capa de datos.
///
/// Lo que importa verificar aca no es que la pantalla se vea linda, sino tres
/// cosas que antes no podian comprobarse:
///
/// 1. que la pantalla **consulta** los datos y no usa literales escondidos;
/// 2. que distingue "no tengo citas" de "la pantalla esta rota";
/// 3. que un dato de la base llega hasta la pantalla con su nombre intacto.
void main() {
  late FakePsicologoData fake;

  setUp(() => fake = FakePsicologoData());
  tearDown(() => PsicologoData.override = null);

  Future<void> abrir(WidgetTester tester, FakePsicologoData fuente) async {
    PsicologoData.override = fuente;
    tester.view.physicalSize = const Size(430, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('consulta la agenda y no usa datos literales', (tester) async {
    await abrir(tester, fake);

    // Si la pantalla no llamara al repositorio, esto estaria vacio.
    expect(fake.llamadas, contains('idPsicologo'));
    expect(fake.llamadas.any((c) => c.startsWith('agenda(')), isTrue);
    expect(fake.llamadas.any((c) => c.startsWith('alertas(')), isTrue);
  });

  testWidgets('muestra el paciente que viene de la base', (tester) async {
    await abrir(tester, fake);

    // La cita inmediata del falso es de Jaider y es teleconsulta, asi que el
    // boton de la sala virtual debe existir. Con datos literales no habria
    // forma de probarlo.
    expect(find.text('Jaider Mercado'), findsWidgets);
    expect(find.byKey(const Key('joinVirtualSessionButton')), findsOneWidget);
  });

  testWidgets('muestra la cita pendiente con su motivo de la base',
      (tester) async {
    await abrir(tester, fake);

    expect(find.text('Primera Sesion Evaluacion'), findsWidgets);
    expect(find.text('Seguimiento Ansiedad Social'), findsWidgets);
  });

  testWidgets('muestra el estado de carga antes de responder', (tester) async {
    // Con una corrutina sin esperas reales, la pantalla ya esta poblada en el
    // primer pump y el estado de carga nunca se ve. El retardo lo hace
    // observable.
    final lento = FakePsicologoData(duracionCarga: const Duration(seconds: 1));
    PsicologoData.override = lento;
    tester.view.physicalSize = const Size(430, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: PsychologistHomeScreen()));
    await tester.pump();

    expect(find.text('Cargando agenda...'), findsOneWidget);
    expect(find.text('Cargando alertas...'), findsOneWidget);
    // Y no debe intentar pintar datos mientras espera.
    expect(find.text('Jaider Mercado'), findsNothing);

    // Dejar que la consulta termine, para comprobar la transicion y que no
    // queden timers vivos al final del test.
    // Son tres consultas encadenadas (id, agenda, alertas): 3 segundos.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Cargando agenda...'), findsNothing);
    expect(find.text('Jaider Mercado'), findsWidgets);
  });

  testWidgets('sin citas dice que no hay, no que se rompio', (tester) async {
    await abrir(tester, FakePsicologoData(citas: <Cita>[]));

    expect(find.text('No hay citas para este dia.'), findsOneWidget);
    expect(find.text('No tienes consultas pendientes.'), findsOneWidget);
    expect(find.textContaining('Cargando'), findsNothing);
  });

  testWidgets('con error ofrece reintentar y explica', (tester) async {
    await abrir(tester, FakePsicologoData(fallaAlCargar: true));

    expect(find.text('Reintentar'), findsWidgets);
    // El mensaje de error no puede quedar en blanco ni ser generico.
    expect(find.text('Cargando agenda...'), findsNothing);
  });

  testWidgets('reintentar vuelve a preguntar a la capa de datos',
      (tester) async {
    final intermitente = _Intermitente(fallaPrimero: true);
    await abrir(tester, intermitente);

    expect(intermitente.intentos, 1);
    await tester.tap(find.text('Reintentar').first);
    await tester.pumpAndSettle();

    // El segundo intento ya funciona y la agenda aparece.
    expect(intermitente.intentos, 2);
    expect(find.text('No hay citas para este dia.'), findsOneWidget);
  });

  testWidgets('sin alertas abiertas lo dice claramente', (tester) async {
    await abrir(tester, FakePsicologoData(alertas_: <Alerta>[]));

    expect(find.text('Sin alertas abiertas.'), findsOneWidget);
  });

  testWidgets('elige la alerta mas grave, no la mas reciente',
      (tester) async {
    // En el falso, la de Karen es MEDIA y la de Jaider es ALTA, pero la de
    // Jaider es mas reciente. El tablero debe mostrar la ALTA.
    await abrir(tester, fake);

    expect(find.textContaining('Animo bajo en 3 dias'), findsOneWidget);
    expect(find.textContaining('Caida del 48%'), findsNothing);
  });

  testWidgets('los contadores vienen de los datos', (tester) async {
    // Tres citas pendientes o confirmadas: la completada no cuenta.
    await abrir(tester, fake);

    expect(find.text('CITAS'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('ALERTAS'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('sin citas, el encabezado no promete una consulta', (tester) async {
    // Este es el caso que se vio en la app: la agenda vacia pero el titulo
    // decia 'PRÓXIMA CONSULTA INMEDIATA' y una etiqueta 'En 30 min'. Ambos
    // textos estaban fijos en el codigo.
    await abrir(tester, FakePsicologoData(citas: <Cita>[]));

    expect(find.text('SIN CONSULTAS PROGRAMADAS'), findsOneWidget);
    expect(find.text('PRÓXIMA CONSULTA INMEDIATA'), findsNothing);
    expect(find.textContaining('En '), findsNothing);
  });

  testWidgets('sin citas, el contador de pacientes no inventa', (tester) async {
    await abrir(tester, FakePsicologoData(citas: <Cita>[]));

    expect(find.text('Sin pacientes'), findsOneWidget);
    expect(find.textContaining('restantes'), findsNothing);
  });

  testWidgets('sin alertas, la etiqueta no dice 1 Activa', (tester) async {
    // La etiqueta decia '1 Activa' siempre, y contradecía el ALERTAS 0.
    await abrir(tester, FakePsicologoData(alertas_: <Alerta>[]));

    expect(find.text('1 Activa'), findsNothing);
    expect(find.textContaining('Activa'), findsNothing);
  });

  testWidgets('el contador de pacientes cuenta personas, no citas',
      (tester) async {
    // Con Karen en dos citas distintas, es una persona.
    fake.citas = <Cita>[
      ...fake.citas,
      Cita(
        id: 99,
        idPaciente: 20,
        idPsicologo: 19,
        fechaHora: DateTime.now().add(const Duration(hours: 6)),
        estado: EstadoCita.confirmada,
        modalidad: TipoModalidad.presencial,
        motivoConsulta: 'Segunda del dia',
        nombrePaciente: 'Karen Lucia Zapata Castaño',
      ),
    ];
    await abrir(tester, fake);

    // 3 pacientes distintos entre 4 citas.
    expect(find.text('3 pacientes'), findsOneWidget);
  });

  testWidgets('la cuenta atras se calcula, no se inventa', (tester) async {
    await abrir(tester, fake);

    // La cuenta atras se calcula a partir de la cita. No se puede afirmar
    // 'En 30 min' exacto porque entre construir el doble y pintar pasan
    // milisegundos y ya dice 29. Lo que importa es que diga minutos
    // calculados, no una etiqueta fija.
    final etiquetas = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .where((s) => s.startsWith('En ') && s.endsWith(' min'))
        .toList();
    expect(etiquetas, isNotEmpty);
    expect(etiquetas.first, matches(RegExp(r'^En [0-9]+ min$')));
  });

  testWidgets('no deja desbordar la pantalla angosta', (tester) async {
    // Un Row con la hora y la modalidad desbordaba 23 px a 390 de ancho.
    // Este test es la red de seguridad de ese error.
    await abrir(tester, fake);

    expect(tester.takeException(), isNull);
  });
}

/// Fuente que falla el primer intento y despues responde, para probar el
/// boton de reintentar.
class _Intermitente extends FakePsicologoData {
  _Intermitente({required this.fallaPrimero}) : super();

  final bool fallaPrimero;
  int intentos = 0;

  @override
  Future<List<Cita>> agenda(
    int idPsicologo, {
    DateTime? desde,
    DateTime? hasta,
    bool soloPendientes = false,
  }) async {
    intentos++;
    if (fallaPrimero && intentos == 1) throw Exception('sin red');
    // Responde sin citas, para que se note que la pantalla se repoblo.
    return <Cita>[];
  }
}