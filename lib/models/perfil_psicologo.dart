import 'package:flutter/foundation.dart';

/// Datos del psicologo que entra, tal como estan en la base.
///
/// Antes el encabezado de la pantalla traia el nombre, el enfoque y el
/// numero de registro escritos a mano en el widget. Con otro psicologo
/// esos textos serian falsos, asi que aqui solo hay informacion que de
/// verdad existe en una columna.
///
/// Lo que **no** aparece: especialidad, enfoque terapeutico y numero de
/// habilitacion. `psicologo` no tiene esas columnas, asi que mostrarlas seria
/// inventarlas. Cuando se agreguen al esquema, este modelo crece.
@immutable
class PerfilPsicologo {
  const PerfilPsicologo({
    required this.id,
    required this.nombre,
    required this.esIndependiente,
    this.tarifaBase,
  });

  final int id;

  /// Viene de `usuario.nombre`. Es la unica fuente: el id del psicologo es la
  /// misma clave que `usuario.id_usuario` (FK compartida).
  final String nombre;

  /// `true` cuando trabaja por su cuenta; `false` cuando esta vinculado a una
  /// empresa (`psicologo.id_empresa`).
  final bool esIndependiente;

  /// Valor de `psicologo.tarifa_base`, tal cual lo guarda la base.
  ///
  /// Se deja sin formatear a proposito: no hay columna de moneda, y suppose un
  /// simbolo seria inventar tambien la unidad.
  final num? tarifaBase;

  /// Como se describe al psicologo en una linea.
  ///
  /// Sale de columnas reales, no de adjetivos inventados.
  String get descripcion =>
      esIndependiente ? 'Practica independiente' : 'Vinculado a empresa';

  factory PerfilPsicologo.desdeFila(Map<String, dynamic> fila) {
    final nombreAnidado = fila['usuario'];
    final nombre = nombreAnidado is Map<String, dynamic>
        ? nombreAnidado['nombre'] as String?
        : null;

    if (nombre == null || nombre.isEmpty) {
      throw const FormatException('El perfil vino sin nombre de usuario');
    }

    final tarifa = fila['tarifa_base'];
    return PerfilPsicologo(
      id: fila['id_psicologo'] as int,
      nombre: nombre,
      esIndependiente: fila['es_independiente'] as bool? ?? false,
      tarifaBase: tarifa is num ? tarifa : null,
    );
  }

  @override
  String toString() => 'PerfilPsicologo($id, $nombre)';
}