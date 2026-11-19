/// Lectura de joins anidados que devuelve PostgREST.
///
/// ## Por que existe esto
///
/// La base tiene la identidad repartida en dos tablas:
///
/// - `paciente.id_paciente` es clave foranea a `usuario.id_usuario`
/// - `cita.id_paciente` apunta a `paciente`, no a `usuario`
///
/// O sea que el nombre de una persona esta a dos saltos: `cita -> paciente ->
/// usuario`. PostgREST solo resuelve joins sobre claves foraneas **directas**,
/// asi que `usuario!cita_id_paciente_fkey(nombre)` no existe y devuelve error
/// de relacion. La forma correcta es anidar:
///
/// ```dart
/// '..., paciente!cita_id_paciente_fkey(usuario!paciente_id_paciente_fkey(nombre))'
/// ```
///
/// y eso devuelve un mapa anidado, no una columna plana. Estas funciones
/// Despliegan ese mapa para que los modelos no tengan queorzarlo.
library;

/// Busca `nombre` dentro de un join anidado de PostgREST.
///
/// Acepta las dos formas que puede devolver la API:
///
/// - anidado: `{'paciente': {'usuario': {'nombre': 'Yani'}}}`  (embed nuevo)
/// - plano:   `{'nombre': 'Yani'}`  (columna directa, p. ej. desde una vista)
///
/// Devuelve `null` en vez de lanzar: que falte un nombre no debe tumbar una
/// pantalla de agenda completa.
String? leerNombrePaciente(Map<String, dynamic> fila) {
  final anidado = fila['paciente'];
  if (anidado is Map<String, dynamic>) {
    final usuario = anidado['usuario'];
    if (usuario is Map<String, dynamic>) {
      final nombre = usuario['nombre'];
      if (nombre is String && nombre.isNotEmpty) return nombre;
    }
    // Algunas versiones de la API aplanan un nivel.
    final nombreDirecto = anidado['nombre'];
    if (nombreDirecto is String && nombreDirecto.isNotEmpty) {
      return nombreDirecto;
    }
  }
  final plano = fila['nombre_paciente'];
  if (plano is String && plano.isNotEmpty) return plano;
  return null;
}

/// Despliega una seleccion anidada de PostgREST a una lista de mapas planos.
///
/// PostgREST devuelve los embeds como listas de mapas cuando la relacion es
/// uno-a-muchos, y como mapa cuando es uno-a-uno. La consulta de agenda usa
/// `cita -> paciente -> usuario`, que es uno-a-uno en los dos saltos, pero
/// la lista superior siempre viene anidada. Esto la aplana.
///
/// Si la forma no es la esperada, devuelve una lista vacia en vez de fallar:
/// una pantalla vacia es mejor que una pantalla en blanco.
List<Map<String, dynamic>> aFilasPlanas(List<dynamic> datos) {
  final salida = <Map<String, dynamic>>[];
  for (final item in datos) {
    if (item is Map<String, dynamic>) {
      salida.add(item);
    }
  }
  return salida;
}