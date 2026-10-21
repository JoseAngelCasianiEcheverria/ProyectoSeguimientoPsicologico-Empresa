import 'package:mindjora_clinica/models/alerta.dart';

/// Calculos del panel de alertas y seguimiento.
///
/// Son funciones puras a proposito: el tablero se puede probar sin Supabase y
/// sin reloj, que es lo que hace fragil el resto de la app.
///
/// ## Ojo con los dias
///
/// "Registrar hoy" y "registro de ayer" son dias calendario, no instantes.
/// Por eso se comparan las fechas sin hora: un registro de las 23:30 de un
/// dia pertenece a ese dia, no al siguiente.
class PanelAlertas {
  const PanelAlertas._();

  /// Porcentaje de dias con registro sobre los dias esperados.
  ///
  /// Devuelve 0 cuando no hay dias esperados: un panel sin pacientes no
  /// tiene adherencia, y marcarlo 0 % seria inventar un dato.
  static int porcentajeAdherencia(int diasConRegistro, int diasEsperados) {
    if (diasEsperados <= 0) return 0;
    final porcentaje = (diasConRegistro * 100 / diasEsperados).round();
    return porcentaje.clamp(0, 100);
  }

  /// Dias consecutivos sin registro, contando desde [hoy] hacia atras.
  ///
  /// Se detiene en el primer dia con registro. Un paciente que registro
  /// anteayer pero no ayer ni hoy lleva dos dias sin registro, no tres.
  static int diasSinRegistro(
    Set<DateTime> diasConRegistro,
    DateTime hoy, {
    int maximo = 30,
  }) {
    var dias = 0;
    var cursor = DateTime(hoy.year, hoy.month, hoy.day);
    while (dias < maximo && !diasConRegistro.contains(cursor)) {
      dias++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return dias;
  }

  /// Dias del calendario en los que el paciente registro.
  ///
  /// El dia se recorta a la fecha: el registro trae la hora y el dia, y dos
  /// registros del mismo dia son el mismo dia.
  static Set<DateTime> diasConRegistro(Iterable<SeguimientoDiario> registros) {
    return registros
        .map((r) => DateTime(r.fecha.year, r.fecha.month, r.fecha.day))
        .toSet();
  }

  /// Alertas ordenadas por gravedad y, a igualdad, por fecha reciente.
  ///
  /// El orden va por el indice de la severidad, nunca por el texto: en
  /// alfabeto, 'CRITICA' va antes que 'ALTA'.
  static List<Alerta> ordenarPorGravedad(Iterable<Alerta> alertas) {
    final lista = List<Alerta>.of(alertas);
    lista.sort((a, b) {
      final porSeveridad = b.severidad.indice.compareTo(a.severidad.indice);
      if (porSeveridad != 0) return porSeveridad;
      return b.fechaAlerta.compareTo(a.fechaAlerta);
    });
    return lista;
  }
}
