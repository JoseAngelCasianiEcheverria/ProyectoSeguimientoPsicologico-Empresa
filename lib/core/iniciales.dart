/// Iniciales de un nombre, para el avatar de la app.
///
/// "Karen Lucia Zapata Castano" -> "KZ". Con un solo nombre se toman las dos
/// primeras letras: "Grofty" -> "GR".
///
/// Vive en `core` porque lo usan el Inicio y la pantalla de Alertas, y antes
/// cada uno tenia su copia.
String iniciales(String? nombre) {
  final limpio = (nombre ?? '').trim();
  if (limpio.isEmpty) return '-';
  final partes = limpio.split(RegExp(r'\s+'));
  if (partes.length == 1) {
    return partes.first.substring(0, partes.first.length >= 2 ? 2 : 1)
        .toUpperCase();
  }
  return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
}
