import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/core/panel_alertas.dart';
import 'package:mindjora_clinica/models/alerta.dart';

void main() {
  group('porcentajeAdherencia', () {
    test('es la proporcion de dias con registro', () {
      expect(PanelAlertas.porcentajeAdherencia(5, 7), 71);
      expect(PanelAlertas.porcentajeAdherencia(7, 7), 100);
      expect(PanelAlertas.porcentajeAdherencia(0, 7), 0);
    });

    test('no supera 100 ni baja de 0', () {
      expect(PanelAlertas.porcentajeAdherencia(9, 7), 100);
      expect(PanelAlertas.porcentajeAdherencia(-2, 7), 0);
    });

    test('sin dias esperados no hay adherencia, no un 0 inventado', () {
      expect(PanelAlertas.porcentajeAdherencia(0, 0), 0);
      expect(PanelAlertas.porcentajeAdherencia(3, 0), 0);
    });
  });

  group('diasSinRegistro', () {
    final hoy = DateTime(2026, 10, 20);

    test('con registro hoy no hay dias sin registro', () {
      final dias = <DateTime>{DateTime(2026, 10, 20), DateTime(2026, 10, 19)};
      expect(PanelAlertas.diasSinRegistro(dias, hoy), 0);
    });

    test('cuenta los dias que faltan hacia atras', () {
      // Registro solo el 18: el 19 y el 20 estan sin registro.
      final dias = <DateTime>{DateTime(2026, 10, 18)};
      expect(PanelAlertas.diasSinRegistro(dias, hoy), 2);
    });

    test('se detiene en el primer dia con registro', () {
      // Registro del 19: solo hoy cuenta.
      final dias = <DateTime>{DateTime(2026, 10, 19)};
      expect(PanelAlertas.diasSinRegistro(dias, hoy), 1);
    });

    test('no cuenta mas alla del tope', () {
      expect(
        PanelAlertas.diasSinRegistro(const <DateTime>{}, hoy, maximo: 5),
        5,
      );
    });
  });

  group('diasConRegistro', () {
    test('recorta la hora: dos registros del mismo dia son un dia', () {
      final registros = <SeguimientoDiario>[
        SeguimientoDiario(
          id: 1,
          idPaciente: 7,
          fecha: DateTime(2026, 10, 20, 8),
          nivelAnimo: 40,
        ),
        SeguimientoDiario(
          id: 2,
          idPaciente: 7,
          fecha: DateTime(2026, 10, 20, 21),
          nivelAnimo: 30,
        ),
      ];
      final dias = PanelAlertas.diasConRegistro(registros);
      expect(dias.length, 1);
      expect(dias.contains(DateTime(2026, 10, 20)), isTrue);
    });
  });

  group('ordenarPorGravedad', () {
    Alerta alerta(int id, Severidad severidad, int horas) => Alerta(
          id: id,
          idPaciente: 7,
          idPsicologo: 19,
          tipo: TipoAlerta.caidaSostenida,
          severidad: severidad,
          estado: EstadoAlerta.abierta,
          motivo: 'motivo',
          fechaAlerta: DateTime(2026, 10, 20).subtract(Duration(hours: horas)),
        );

    test('la mas grave va primero, no la mas reciente', () {
      final lista = PanelAlertas.ordenarPorGravedad([
        alerta(1, Severidad.media, 1),
        alerta(2, Severidad.critica, 50),
        alerta(3, Severidad.alta, 10),
      ]);
      expect(lista.map((a) => a.severidad.valorBase),
          ['CRITICA', 'ALTA', 'MEDIA']);
    });

    test('a igual severidad va la mas reciente', () {
      final lista = PanelAlertas.ordenarPorGravedad([
        alerta(1, Severidad.alta, 30),
        alerta(2, Severidad.alta, 2),
      ]);
      expect(lista.map((a) => a.id), [2, 1]);
    });
  });
}
