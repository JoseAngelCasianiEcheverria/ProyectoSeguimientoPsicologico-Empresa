import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/core/join_reader.dart';
import 'package:mindjora_clinica/models/alerta.dart';
import 'package:mindjora_clinica/models/cita.dart';

void main() {
  group('EstadoCita', () {
    test('COMPLETADA se muestra como Realizada', () {
      // La app dice "Realizada" y la columna se llama COMPLETADA. Este test
      // existe para que nadie "arregle" uno de los dos y rompa el otro.
      expect(EstadoCita.desdeBase('COMPLETADA'), EstadoCita.completada);
      expect(EstadoCita.completada.etiqueta, 'Realizada');
      expect(EstadoCita.completada.valorBase, 'COMPLETADA');
    });

    test('rechaza un estado que no existe', () {
      expect(() => EstadoCita.desdeBase('REALIZADA'), throwsFormatException);
      expect(() => EstadoCita.desdeBase('realizada'), throwsFormatException);
    });

    test('solo pendiente y confirmada ocupan horario', () {
      // Mismo criterio que el indice unico parcial uq_cita_slot.
      expect(EstadoCita.pendiente.ocupaSlot, isTrue);
      expect(EstadoCita.confirmada.ocupaSlot, isTrue);
      expect(EstadoCita.cancelada.ocupaSlot, isFalse);
      expect(EstadoCita.completada.ocupaSlot, isFalse);
    });
  });

  group('EstadoDisponibilidad', () {
    test('NO_DISPONIBLE se muestra como Ocupado', () {
      expect(EstadoDisponibilidad.desdeBase('NO_DISPONIBLE'),
          EstadoDisponibilidad.noDisponible);
      expect(EstadoDisponibilidad.noDisponible.etiqueta, 'Ocupado');
    });

    test('OCUPADA no existe en la base', () {
      expect(() => EstadoDisponibilidad.desdeBase('OCUPADA'),
          throwsFormatException);
    });
  });

  group('TipoModalidad', () {
    test('mapea los tres valores del enum', () {
      expect(TipoModalidad.desdeBase('PRESENCIAL'), TipoModalidad.presencial);
      expect(TipoModalidad.desdeBase('TELECONSULTA'),
          TipoModalidad.teleconsulta);
      expect(TipoModalidad.desdeBase('VIDEO'), TipoModalidad.video);
      expect(TipoModalidad.teleconsulta.etiqueta, 'Teleconsulta');
    });
  });

  group('Severidad', () {
    test('mapea los cuatro valores de la base', () {
      expect(Severidad.desdeBase('BAJA'), Severidad.baja);
      expect(Severidad.desdeBase('MEDIA'), Severidad.media);
      expect(Severidad.desdeBase('ALTA'), Severidad.alta);
      expect(Severidad.desdeBase('CRITICA'), Severidad.critica);
    });

    test('el indice ordena de menos a mas grave', () {
      expect(Severidad.baja.indice, lessThan(Severidad.critica.indice));
      expect(Severidad.todas.first, Severidad.baja);
      expect(Severidad.todas.last, Severidad.critica);
    });

    test('urgente incluye alta y critica, no las otras', () {
      expect(Severidad.alta.esUrgente, isTrue);
      expect(Severidad.critica.esUrgente, isTrue);
      expect(Severidad.media.esUrgente, isFalse);
      expect(Severidad.baja.esUrgente, isFalse);
      expect(Severidad.critica.esCritica, isTrue);
      expect(Severidad.alta.esCritica, isFalse);
    });

    test('rechaza una severidad desconocida', () {
      expect(() => Severidad.desdeBase('URGENTE'), throwsFormatException);
    });

    test('los valores repetidos son el mismo objeto', () {
      // Con una clase de instancias constantes, la identidad funciona igual
      // que con un enum.
      expect(Severidad.desdeBase('ALTA'), same(Severidad.alta));
    });
  });

  group('leerNombrePaciente', () {
    test('lee el join anidado de dos saltos', () {
      // cita -> paciente -> usuario
      final fila = {
        'id_cita': 1,
        'paciente': {
          'id_paciente': 4,
          'usuario': {'nombre': 'Karen Lucia Zapata Castano'},
        },
      };
      expect(leerNombrePaciente(fila), 'Karen Lucia Zapata Castano');
    });

    test('lee tambien el formato plano', () {
      expect(leerNombrePaciente({'nombre_paciente': 'Jaider Mercado'}),
          'Jaider Mercado');
    });

    test('devuelve null en vez de fallar si no viene el nombre', () {
      // Una agenda sin un nombre no debe tirar la pantalla entera abajo.
      expect(leerNombrePaciente({'id_cita': 1}), isNull);
      expect(leerNombrePaciente({'paciente': null}), isNull);
      expect(leerNombrePaciente({'paciente': <String, dynamic>{}}), isNull);
      expect(leerNombrePaciente({'nombre_paciente': ''}), isNull);
    });
  });

  group('Cita.desdeFila', () {
    Map<String, dynamic> fila({
      String estado = 'CONFIRMADA',
      String modalidad = 'TELECONSULTA',
      String? motivo = 'Primera Sesion Evaluacion',
    }) =>
        {
          'id_cita': 7,
          'id_paciente': 3,
          'id_psicologo': 1,
          'fecha_hora': '2026-10-16T15:00:00+00:00',
          'estado_cita': estado,
          'modalidad': modalidad,
          'motivo_consulta': motivo,
          'paciente': {
            'usuario': {'nombre': 'Jaider Mercado'},
          },
        };

    test('convierte una fila completa', () {
      final cita = Cita.desdeFila(fila());
      expect(cita.id, 7);
      expect(cita.idPsicologo, 1);
      expect(cita.estado, EstadoCita.confirmada);
      expect(cita.modalidad, TipoModalidad.teleconsulta);
      expect(cita.motivoConsulta, 'Primera Sesion Evaluacion');
      expect(cita.nombrePaciente, 'Jaider Mercado');
    });

    test('tolera motivo null', () {
      final cita = Cita.desdeFila(fila(motivo: null));
      expect(cita.motivoConsulta, isNull);
    });

    test('falla si no viene fecha_hora', () {
      final f = fila()..remove('fecha_hora');
      expect(() => Cita.desdeFila(f), throwsFormatException);
    });
  });

  group('Alerta.desdeFila', () {
    test('convierte una fila generada por el trigger', () {
      final alerta = Alerta.desdeFila({
        'id_alerta': 1,
        'id_paciente': 5,
        'id_psicologo': 1,
        'tipo_alerta': 'CAIDA_SOSTENIDA',
        'severidad': 'MEDIA',
        'estado': 'ABIERTA',
        'motivo': 'Caida del 48% frente a la media de 7 dias (68 -> 35).',
        'fecha_alerta': '2026-10-16T20:00:00+00:00',
        'paciente': {
          'usuario': {'nombre': 'Karen Lucia Zapata Castano'},
        },
      });
      expect(alerta.tipo, TipoAlerta.caidaSostenida);
      expect(alerta.severidad, Severidad.media);
      expect(alerta.abierta, isTrue);
      expect(alerta.nombrePaciente, 'Karen Lucia Zapata Castano');
      expect(alerta.motivo, contains('48%'));
    });

    test('acepta id_psicologo nulo', () {
      // El trigger lo resuelve de la cita mas reciente. Un paciente sin citas
      // deja la alerta sin psicologo, y eso no puede romper la lectura.
      final alerta = Alerta.desdeFila({
        'id_alerta': 2,
        'id_paciente': 5,
        'id_psicologo': null,
        'tipo_alerta': 'ANIMO_BAJO_CONSECUTIVO',
        'severidad': 'ALTA',
        'estado': 'ABIERTA',
        'motivo': 'Animo bajo en 3 dias consecutivos.',
        'fecha_alerta': '2026-10-16T20:00:00+00:00',
      });
      expect(alerta.idPsicologo, isNull);
      expect(alerta.severidad.esUrgente, isTrue);
      expect(alerta.nombrePaciente, isNull);
    });
  });

  group('SeguimientoDiario', () {
    test('convierte una fila', () {
      final s = SeguimientoDiario.desdeFila({
        'id_registro': 3,
        'id_paciente': 4,
        'fecha': '2026-10-16',
        'nivel_animo': 35,
        'es_critico': false,
        'comentarios': 'Mal dia',
      });
      expect(s.id, 3);
      expect(s.nivelAnimo, 35);
      expect(s.esBajo, isFalse);
      expect(s.comentarios, 'Mal dia');
    });

    test('esBajo usa el umbral 20 del trigger', () {
      SeguimientoDiario con(int nivel) => SeguimientoDiario(
            id: 1,
            idPaciente: 1,
            fecha: DateTime(2026, 10, 16),
            nivelAnimo: nivel,
          );
      expect(con(19).esBajo, isTrue);
      expect(con(20).esBajo, isFalse);
      // Sin registro de animo no se puede afirmar que este bajo.
      expect(con(0).esBajo, isTrue);
    });
  });
}