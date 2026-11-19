import 'package:flutter/foundation.dart';

/// Datos del psicologo que entra, tal como estan en la base.
///
/// Antes el encabezado de la pantalla traia el nombre, el enfoque y el
/// numero de registro escritos a mano en el widget. Con otro psicologo
/// esos textos serian falsos, asi que aqui solo hay informacion que de
/// verdad existe en una columna.
///
/// Las credenciales profesionales **no** viven en `psicologo`: la migracion
/// 14 las movio a `solicitud_psicologo`, porque `psicologo` se lee con
/// `USING (true)` (es el catalogo que ven los pacientes) y un telefono o una
/// colegiatura ahi quedaban a la vista de cualquier cuenta. Por eso llegan
/// aparte y son de solo lectura en la app: las valida administracion.
@immutable
class PerfilPsicologo {
  const PerfilPsicologo({
    required this.id,
    required this.nombre,
    required this.esIndependiente,
    this.tarifaBase,
    this.email,
    this.fotoUrl,
    this.estadoSolicitud,
    this.tituloProfesional,
    this.numeroColegiatura,
    this.telefono,
    this.enfoques = const <String>[],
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
  /// Se deja sin formatear a proposito: no hay columna de moneda, y suponer un
  /// simbolo seria inventar tambien la unidad.
  final num? tarifaBase;

  /// `usuario.email`. Es el correo de acceso, no una preferencia de contacto.
  final String? email;

  /// URL publica de la foto de perfil, ya resuelta contra el bucket por el
  /// repositorio (`usuario.avatar_url` guarda la ruta, no la URL).
  final String? fotoUrl;

  /// Estado de la solicitud de alta: `PENDIENTE`, `APROBADA` o `RECHAZADA`.
  /// `null` cuando la cuenta no tiene fila en `solicitud_psicologo` (cuentas
  /// anteriores a la migracion 14, como la de la siembra demo).
  final String? estadoSolicitud;

  /// Credenciales declaradas en el alta. Pueden venir nulas.
  final String? tituloProfesional;
  final String? numeroColegiatura;
  final String? telefono;

  /// `solicitud_psicologo.enfoques`.
  final List<String> enfoques;

  /// Como se describe al psicologo en una linea.
  String get descripcion =>
      esIndependiente ? 'Practica independiente' : 'Vinculado a empresa';

  /// `true` cuando el encabezado ya tiene nombre.
  bool get tieneNombre => nombre.trim().isNotEmpty;

  /// `true` si administracion ya valido el alta.
  bool get altaValidada => estadoSolicitud == 'APROBADA';

  static String? _texto(Object? valor) {
    if (valor is! String) return null;
    final limpio = valor.trim();
    return limpio.isEmpty ? null : limpio;
  }

  /// Arma el perfil con la fila de `psicologo` (con `usuario` embebido) y,
  /// opcionalmente, la de `solicitud_psicologo`.
  factory PerfilPsicologo.desdeFila(
    Map<String, dynamic> fila, {
    Map<String, dynamic>? solicitud,
    String? fotoUrl,
  }) {
    final usuario = fila['usuario'];
    final nombre = usuario is Map<String, dynamic>
        ? _texto(usuario['nombre'])
        : null;

    if (nombre == null) {
      throw const FormatException('El perfil vino sin nombre de usuario');
    }

    final tarifa = fila['tarifa_base'];
    final ficha = solicitud ?? const <String, dynamic>{};
    final enfoquesBrutos = ficha['enfoques'];
    return PerfilPsicologo(
      id: fila['id_psicologo'] as int,
      nombre: nombre,
      esIndependiente: fila['es_independiente'] as bool? ?? false,
      tarifaBase: tarifa is num ? tarifa : null,
      email: usuario is Map<String, dynamic> ? _texto(usuario['email']) : null,
      fotoUrl: fotoUrl,
      estadoSolicitud: _texto(ficha['estado']),
      tituloProfesional: _texto(ficha['titulo_profesional']),
      numeroColegiatura: _texto(ficha['numero_colegiatura']),
      telefono: _texto(ficha['telefono']),
      enfoques: enfoquesBrutos is List
          ? enfoquesBrutos.whereType<String>().toList(growable: false)
          : const <String>[],
    );
  }

  @override
  String toString() => 'PerfilPsicologo($id, $nombre)';

  /// Copia con el nombre o la foto cambiados.
  ///
  /// No acepta `null` para limpiar un campo: la pantalla solo escribe valores
  /// nuevos, nunca vacia la foto.
  PerfilPsicologo copyWith({String? nombre, String? fotoUrl}) =>
      PerfilPsicologo(
        id: id,
        nombre: nombre ?? this.nombre,
        esIndependiente: esIndependiente,
        tarifaBase: tarifaBase,
        email: email,
        fotoUrl: fotoUrl ?? this.fotoUrl,
        estadoSolicitud: estadoSolicitud,
        tituloProfesional: tituloProfesional,
        numeroColegiatura: numeroColegiatura,
        telefono: telefono,
        enfoques: enfoques,
      );
}
