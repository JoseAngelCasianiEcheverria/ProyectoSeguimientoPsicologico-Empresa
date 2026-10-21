/// Como se dice un instante en palabras.
///
/// "Hace 6 dias", "En 8 dias", "Manana", "Hoy".
///
/// La comparacion es por dia calendario, no por horas: una cita de manana a
/// las 8:00 sigue siendo manana, y a las 23:30 de hoy no es "manana" todavia.
String tiempoRelativo(DateTime fecha, {DateTime? ahora}) {
  final referencia = ahora ?? DateTime.now();
  final minutos = fecha.difference(referencia).inMinutes;
  if (minutos.abs() < 1) return 'Ahora';

  final dias = DateTime(fecha.year, fecha.month, fecha.day)
      .difference(DateTime(referencia.year, referencia.month, referencia.day))
      .inDays;

  if (dias == 0) {
    if (minutos.abs() < 60) {
      return minutos > 0 ? 'En $minutos min' : 'Hace $minutos min';
    }
    final horas = minutos.abs() ~/ 60;
    return minutos > 0 ? 'En $horas h' : 'Hace $horas h';
  }
  if (dias == 1) return 'Mañana';
  if (dias == -1) return 'Ayer';
  if (dias > 0) return 'En $dias días';
  return 'Hace ${-dias} días';
}
