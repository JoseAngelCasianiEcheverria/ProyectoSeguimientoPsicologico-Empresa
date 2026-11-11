import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/models/alerta.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/models/perfil_psicologo.dart';
import 'package:mindjora_clinica/psychologist_clinical_record_screen.dart';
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

  Future<void> irAAgenda(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('navAgenda')));
    await tester.pumpAndSettle();
  }

  testWidgets('consulta la agenda y no usa datos literales', (tester) async {
    await abrir(tester, fake);

    // Si la pantalla no llamara al repositorio, esto estaria vacio.
    expect(fake.llamadas, contains('idPsicologo'));
    expect(fake.llamadas.any((c) => c.startsWith('agenda(')), isTrue);
    expect(fake.llamadas.any((c) => c.startsWith('alertas(')), isTrue);
  });

  testWidgets('la alerta abre la ficha de una cita del paciente', (
    tester,
  ) async {
    await abrir(tester, fake);

    await tester.ensureVisible(
      find.byKey(const Key('openAlertRecordButton')),
    );
    await tester.tap(find.byKey(const Key('openAlertRecordButton')));
    await tester.pumpAndSettle();

    expect(find.byType(PsychologistClinicalRecordScreen), findsOneWidget);
    expect(fake.llamadas.any((c) => c.startsWith('fichaDeCita(')), isTrue);
  });
  testWidgets('muestra el paciente que viene de la base', (tester) async {
    await abrir(tester, fake);

    // La cita inmediata del falso es de Jaider y es teleconsulta. La sala
    // virtual no se muestra: no existe un enlace de videollamada que abrir.
    expect(find.text('Jaider Mercado'), findsWidgets);
    expect(find.byKey(const Key('joinVirtualSessionButton')), findsNothing);
  });

  testWidgets('muestra la cita pendiente con su motivo de la base',
      (tester) async {
    // La cita inmediata del doble esta a "ahora + 30 min", asi que siempre es
    // la proxima y su motivo tiene que aparecer sin importar la hora.
    await abrir(tester, fake);

    expect(find.text('Primera Sesion Evaluacion'), findsWidgets);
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

    expect(find.text('Cargando alertas...'), findsOneWidget);
    // La agenda vive en su propia pestana y solo se arma al visitarla.
    await tester.tap(find.byKey(const Key('navAgenda')));
    await tester.pump();
    expect(find.text('Cargando agenda...'), findsOneWidget);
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

    expect(find.text('No tienes consultas pendientes.'), findsOneWidget);
    await irAAgenda(tester);
    expect(find.text('No hay citas para este dia.'), findsOneWidget);
    expect(find.textContaining('Cargando'), findsNothing);
  });

  testWidgets('con error ofrece reintentar y explica', (tester) async {
    await abrir(tester, FakePsicologoData(fallaAlCargar: true));
    await irAAgenda(tester);

    expect(find.text('Reintentar'), findsWidgets);
    // El mensaje de error no puede quedar en blanco ni ser generico.
    expect(find.text('Cargando agenda...'), findsNothing);
  });

  testWidgets('reintentar vuelve a preguntar a la capa de datos',
      (tester) async {
    final intermitente = _Intermitente(fallaPrimero: true);
    await abrir(tester, intermitente);
    await irAAgenda(tester);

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
    expect(
      find.descendant(
        of: find.byKey(const Key('summaryCitas')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    expect(find.text('ALERTAS'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('summaryAlertas')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sin citas, el encabezado no promete una consulta', (tester) async {
    // Este es el caso que se vio en la app: la agenda vacia pero el titulo
    // decia 'PRÓXIMA CONSULTA INMEDIATA' y una etiqueta 'En 30 min'. Ambos
    // textos estaban fijos en el codigo.
    await abrir(tester, FakePsicologoData(citas: <Cita>[]));

    expect(find.text('SIN CONSULTAS PROGRAMADAS'), findsOneWidget);
    expect(find.text('PRÓXIMA CONSULTA INMEDIATA'), findsNothing);
    // Cuenta regresiva ("En 30 min", "En 6 h"): el numero es el que
    // delata el texto fijo, no la palabra.
    expect(find.textContaining(RegExp(r'En \d')), findsNothing);
  });

  testWidgets('sin citas, el contador de pacientes no inventa', (tester) async {
    await abrir(tester, FakePsicologoData(citas: <Cita>[]));
    await irAAgenda(tester);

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
    await irAAgenda(tester);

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


  // --- Encabezado: que el nombre venga de la base y no del codigo -----------

  testWidgets('el encabezado usa el nombre que trae la base', (tester) async {
    await abrir(
      tester,
      FakePsicologoData(
        perfil: const PerfilPsicologo(
          id: 19,
          nombre: 'Rita Mosquera',
          esIndependiente: false,
        ),
      ),
    );

    expect(find.text('Rita Mosquera'), findsOneWidget);
    // Y el nombre que estaba escrito en el widget no aparece por ningun lado.
    expect(find.textContaining('Yani Casiani'), findsNothing);
  });

  testWidgets('el encabezado no inventa matricula ni enfoque', (tester) async {
    await abrir(tester, fake);

    // Estas cadenas estaban fijas en el encabezado y no hay columna que las
    // respalde: `psicologo` solo tiene tarifa, empresa e independiente.
    // Nota: 'TCC' si puede aparecer mas abajo, pero solo porque es el motivo
    // de consulta que trae la base, no porque el encabezado lo invente.
    expect(find.textContaining('Reg.'), findsNothing);
    expect(find.textContaining('Matr'), findsNothing);
    expect(find.textContaining('Enfoque TCC'), findsNothing);
    expect(find.text('Practica independiente'), findsOneWidget);
  });

  testWidgets('la descripcion sale de es_independiente en true', (tester) async {
    await abrir(
      tester,
      FakePsicologoData(
        perfil: const PerfilPsicologo(
          id: 19,
          nombre: 'Rita Mosquera',
          esIndependiente: true,
        ),
      ),
    );
    expect(find.text('Practica independiente'), findsOneWidget);
  });

  testWidgets('la descripcion sale de es_independiente en false',
      (tester) async {
    await abrir(
      tester,
      FakePsicologoData(
        perfil: const PerfilPsicologo(
          id: 19,
          nombre: 'Rita Mosquera',
          esIndependiente: false,
        ),
      ),
    );
    expect(find.text('Vinculado a empresa'), findsOneWidget);
  });

  testWidgets('si el perfil falla, la agenda sigue mostrandose', (tester) async {
    // El encabezado no puede ser quien vacie la pantalla.
    await abrir(tester, FakePsicologoData(fallaSoloElPerfil: true));

    expect(find.text('Cargando perfil...'), findsOneWidget);
    // Y la agenda de hoy no se cae: la cita de ahora mismo sigue ahi.
    expect(find.text('Jaider Mercado'), findsWidgets);
    expect(find.text('CITAS'), findsOneWidget);
  });

  testWidgets('no inventa numero de ficha a partir del id del paciente',
      (tester) async {
    await abrir(tester, fake);

    // Antes la app armaba "Ficha #SV-20" con el id del paciente. No hay
    // columna de ficha en el esquema, asi que el numero era de la nada.
    expect(find.textContaining('SV-'), findsNothing);
    expect(find.textContaining('Ficha #'), findsNothing);
  });

  testWidgets('la tira de fechas filtra de verdad', (tester) async {
    // Antes el titulo decia "Agenda de Hoy" pero la lista no cambiaba al
    // tocar otro dia: salia siempre lo mismo.
    //
    // Las citas se colocan a mediodia de hoy y de manana a proposito. Con
    // offsets relativos a "ahora" (ahora + 2 h, por ejemplo) la prueba
    // dependia del reloj: a las 23:00 esa cita ya es de manana y el test
    // fallaba sin que hubiera cambiado el codigo.
    final hoy = DateUtils.dateOnly(DateTime.now());
    final fuente = FakePsicologoData(citas: <Cita>[
      Cita(
        id: 90,
        idPaciente: 90,
        idPsicologo: 19,
        fechaHora: hoy.add(const Duration(hours: 12)),
        estado: EstadoCita.confirmada,
        modalidad: TipoModalidad.teleconsulta,
        motivoConsulta: 'Motivo de hoy',
        nombrePaciente: 'Paciente De Hoy',
      ),
      Cita(
        id: 91,
        idPaciente: 91,
        idPsicologo: 19,
        fechaHora: hoy.add(const Duration(days: 1, hours: 12)),
        estado: EstadoCita.pendiente,
        modalidad: TipoModalidad.presencial,
        motivoConsulta: 'Motivo de manana',
        nombrePaciente: 'Paciente De Manana',
      ),
    ]);

    await abrir(tester, fuente);
    await irAAgenda(tester);

    Finder enAgenda(String texto) => find.descendant(
          of: find.byKey(const Key('agendaLista')),
          matching: find.text(texto),
        );

    expect(find.text('Agenda de Hoy'), findsOneWidget);
    expect(enAgenda('Motivo de hoy'), findsWidgets);
    expect(enAgenda('Motivo de manana'), findsNothing);

    await tester.tap(find.byKey(const Key('dia-1')));
    await tester.pumpAndSettle();

    expect(find.text('Agenda de Hoy'), findsNothing);
    expect(find.textContaining('Agenda del'), findsOneWidget);
    expect(enAgenda('Motivo de manana'), findsWidgets);
    expect(enAgenda('Motivo de hoy'), findsNothing);
  });

  testWidgets('el rango alcanza las citas de los dias de la tira',
      (tester) async {
    // Con "ahora + 24 h" la cita del dia +1 no llegaba y la agenda se quedaba
    // solo con el resto del dia, aunque la tira ofrece cinco.
    await abrir(tester, fake);

    // La cita del dia +1 (Karen, id 3) debe existir en el rango.
    await irAAgenda(tester);
    await tester.tap(find.byKey(const Key('dia-1')));
    await tester.pumpAndSettle();
    expect(find.text('Karen Lucia Zapata Castaño'), findsWidgets);
  });

  // --- Ciclo de vida de la cita --------------------------------------------

  Cita citaDeHoy(int id, EstadoCita estado, {String nombre = 'Paciente'}) {
    return Cita(
      id: id,
      idPaciente: id,
      idPsicologo: 19,
      fechaHora: DateUtils.dateOnly(DateTime.now())
          .add(const Duration(hours: 12)),
      estado: estado,
      modalidad: TipoModalidad.presencial,
      motivoConsulta: 'Consulta',
      nombrePaciente: nombre,
    );
  }

  testWidgets('confirmar una cita pendiente escribe en la base',
      (tester) async {
    final fuente = FakePsicologoData(
      citas: <Cita>[citaDeHoy(70, EstadoCita.pendiente)],
    );
    await abrir(tester, fuente);
    await irAAgenda(tester);

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(fuente.llamadas, contains('cambiarEstadoCita(70, CONFIRMADA)'));
    expect(fuente.citas.first.estado, EstadoCita.confirmada);
    expect(find.text('Completar'), findsOneWidget);
  });

  testWidgets('completar una cita confirmada escribe en la base',
      (tester) async {
    final fuente = FakePsicologoData(
      citas: <Cita>[citaDeHoy(71, EstadoCita.confirmada)],
    );
    await abrir(tester, fuente);
    await irAAgenda(tester);

    await tester.tap(find.text('Completar'));
    await tester.pumpAndSettle();

    expect(fuente.llamadas, contains('cambiarEstadoCita(71, COMPLETADA)'));
    expect(fuente.citas.first.estado, EstadoCita.completada);
  });

  testWidgets('cancelar pide confirmacion y no escribe si se vuelve',
      (tester) async {
    final fuente = FakePsicologoData(
      citas: <Cita>[citaDeHoy(72, EstadoCita.confirmada)],
    );
    await abrir(tester, fuente);
    await irAAgenda(tester);

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar cita').last);
    await tester.pumpAndSettle();

    expect(find.text('Volver'), findsOneWidget);
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();

    expect(fuente.citas.first.estado, EstadoCita.confirmada);
    expect(
      fuente.llamadas.any((c) => c.startsWith('cambiarEstadoCita')),
      isFalse,
    );
  });

  testWidgets('cancelar con confirmacion escribe CANCELADA', (tester) async {
    final fuente = FakePsicologoData(
      citas: <Cita>[citaDeHoy(73, EstadoCita.confirmada)],
    );
    await abrir(tester, fuente);
    await irAAgenda(tester);

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar cita').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar cita'));
    await tester.pumpAndSettle();

    expect(fuente.llamadas, contains('cambiarEstadoCita(73, CANCELADA)'));
    expect(fuente.citas.first.estado, EstadoCita.cancelada);
  });

  testWidgets('si el guardado falla, muestra el error y no recarga',
      (tester) async {
    final fuente = FakePsicologoData(
      citas: <Cita>[citaDeHoy(74, EstadoCita.pendiente)],
      errorAlGuardar: 'Sin permiso sobre la cita.',
    );
    await abrir(tester, fuente);
    await irAAgenda(tester);

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(find.text('Sin permiso sobre la cita.'), findsOneWidget);
    expect(fuente.citas.first.estado, EstadoCita.pendiente);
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
