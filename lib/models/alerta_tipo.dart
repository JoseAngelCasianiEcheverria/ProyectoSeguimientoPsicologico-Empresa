/// Tipo de alerta clinica.
///
/// Refleja `public.tipo_alerta`. Solo hay dos, y las genera el trigger
/// `evaluar_deterioro` de la base, no la app.
enum TipoAlerta {
  animoBajoConsecutivo('ANIMO_BAJO_CONSECUTIVO', 'Animo bajo consecutivo'),
  caidaSostenida('CAIDA_SOSTENIDA', 'Caida sostenida del animo');

  const TipoAlerta(this.valorBase, this.etiqueta);

  final String valorBase;
  final String etiqueta;

  static TipoAlerta desdeBase(String valor) {
    return values.firstWhere(
      (v) => v.valorBase == valor,
      orElse: () => throw FormatException('Tipo de alerta desconocido: $valor'),
    );
  }
}

/// Estado de una alerta.
///
/// **Ojo con el nombre.** Antes de la migracion 6 el valor era el booleano
/// `atendida`. Ahora es un enum `estado_alerta`. Mismo concepto, otro nombre.
enum EstadoAlerta {
  abierta('ABIERTA'),
  atendida('ATENDIDA'),
  descartada('DESCARTADA');

  const EstadoAlerta(this.valorBase);

  final String valorBase;

  static EstadoAlerta desdeBase(String valor) {
    return values.firstWhere(
      (v) => v.valorBase == valor,
      orElse: () => throw FormatException('Estado de alerta desconocido: $valor'),
    );
  }
}