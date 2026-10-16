import 'package:flutter/foundation.dart';

/// Severidad de una alerta clinica.
///
/// ## Por que es una clase y no un enum
///
/// `SeveredadAlerta` como `enum` Enhanced no se resolvia desde ningun otro
/// archivo del proyecto, ni declarandolo solo, ni renombrandolo, ni moviendolo
/// de archivo. El analizador reportaba `undefined_class` en el punto de uso
/// mientras el propio archivo se analizaba limpio, sin ningun error en la
/// declaracion. Los seis enums que si funcionan (`TipoAlerta`, `EstadoAlerta`,
/// `TipoModalidad`, `EstadoCita`, `EstadoDisponibilidad`) no dan problema.
///
/// Una clase con instancias constantes evita el constructo y aporta lo mismo:
/// comparacion por identidad, valores cerrados en tiempo de compilacion y
/// nombres legibles en las llamadas.
///
/// Con esta clase, dos alertas de severidad alta son el mismo objeto y el
/// operador `==` funciona, igual que con el enum.
@immutable
class Severidad {
  const Severidad(this.valorBase, this.etiqueta, this.indice);

  /// Valor exacto de la columna `alerta.severidad`.
  final String valorBase;

  /// Texto que ve la persona.
  final String etiqueta;

  /// Gravedad de 0 a 3. El tablero ordena por este numero, nunca por texto:
  /// ordenar por `'CRITICA' > 'ALTA'` daria falso, porque en el alfabeto 'C'
  /// va antes que 'A'.
  final int indice;

  bool get esCritica => indice == 3;

  /// `true` desde `ALTA` hacia arriba, que es lo que el tablero marca urgente.
  bool get esUrgente => indice >= 2;

  static const Severidad baja = Severidad('BAJA', 'Baja', 0);
  static const Severidad media = Severidad('MEDIA', 'Media', 1);
  static const Severidad alta = Severidad('ALTA', 'Alta', 2);
  static const Severidad critica = Severidad('CRITICA', 'Critica', 3);

  /// Todos los valores, de menos a mas grave.
  static const List<Severidad> todas = [baja, media, alta, critica];

  /// Convierte el valor de la base, por ejemplo `'ALTA'`.
  ///
  /// Lanza [FormatException] si el valor no existe. Una severidad de la base
  /// sin equivalente en el cliente es un error de despliegue, y conviene que
  /// se note al leer y no que aparezca como un hueco silencioso en pantalla.
  static Severidad desdeBase(String valor) {
    return todas.firstWhere(
      (s) => s.valorBase == valor,
      orElse: () => throw FormatException('Severidad desconocida: $valor'),
    );
  }

  @override
  String toString() => 'Severidad($valorBase)';
}