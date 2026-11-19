/// Instrumentos psicometricos de la bateria del psicologo.
///
/// El texto de los items y de las opciones sale de los PDF de
/// `TESTS PSICOLOGICOS/`, transcrito sin corregir. Las bandas de
/// interpretacion solo existen donde el PDF las trae; el resto devuelve
/// `null` y la pantalla lo muestra como pendiente.
///
/// PENDIENTE: el ASRS-V1.1 no trae regla de corte en el PDF (Anexo 1) y el
/// PHQ-9 tampoco trae bandas. Verificar con el psicologo antes de publicar.
library;

/// Una opcion de respuesta. [valor] es lo que suma al puntaje total.
class OpcionRespuesta {
  const OpcionRespuesta(this.etiqueta, this.valor);

  final String etiqueta;
  final int valor;
}

/// Un item del instrumento.
///
/// * [invertido]: se puntua al reves (PSS-14).
/// * [opcionesConPunto]: para instrumentos de acuerdo/desacuerdo, el item
///   suma 1 si la opcion elegida esta en el conjunto y 0 si no (AQ-10).
class ItemTest {
  const ItemTest(this.texto, {this.invertido = false, this.opcionesConPunto});

  final String texto;
  final bool invertido;
  final Set<int>? opcionesConPunto;
}

/// Un instrumento completo.
class InstrumentoTest {
  const InstrumentoTest({
    required this.codigo,
    required this.nombre,
    required this.dominio,
    required this.instruccion,
    required this.fuente,
    required this.opciones,
    required this.items,
  });

  /// Codigo estable: es la clave en `test_psicometrico.codigo`.
  final String codigo;
  final String nombre;
  final String dominio;
  final String instruccion;

  /// Archivo del que se transcribio.
  final String fuente;
  final List<OpcionRespuesta> opciones;
  final List<ItemTest> items;

  int get total => items.length;

  /// Puntaje maximo posible.
  int get maximo {
    final maxOpcion = opciones.length - 1;
    return items.fold<int>(0, (suma, item) {
      if (item.opcionesConPunto != null) return suma + 1;
      return suma + maxOpcion;
    });
  }

  /// Suma los puntos de las respuestas. Un `null` cuenta como 0.
  int puntajeTotal(List<int?> respuestas) {
    var total = 0;
    for (var i = 0; i < items.length; i++) {
      final respuesta = i < respuestas.length ? respuestas[i] : null;
      if (respuesta == null) continue;
      total += _puntos(items[i], respuesta);
    }
    return total;
  }

  int _puntos(ItemTest item, int respuesta) {
    final conPunto = item.opcionesConPunto;
    if (conPunto != null) return conPunto.contains(respuesta) ? 1 : 0;
    if (item.invertido) return (opciones.length - 1) - respuesta;
    return respuesta;
  }

  /// Banda de interpretacion, o `null` si el PDF no la define.
  String? interpretar(int puntaje) {
    switch (codigo) {
      case 'GAD-7':
        if (puntaje <= 4) return 'Ansiedad mínima';
        if (puntaje <= 9) return 'Ansiedad leve';
        if (puntaje <= 14) return 'Ansiedad moderada';
        return 'Ansiedad moderada a grave';
      case 'AQ-10':
        return puntaje > 6
            ? 'Conviene remitir a valoración especializada'
            : 'Sin indicio de remisión';
      default:
        return null;
    }
  }

  /// `true` cuando el PDF pide atencion inmediata con ese puntaje.
  bool get requiereRevisionHumana => codigo == 'PHQ-9';
}

const List<OpcionRespuesta> _frecuencia14Dias = <OpcionRespuesta>[
  OpcionRespuesta('Para nada', 0),
  OpcionRespuesta('Varios días', 1),
  OpcionRespuesta('Más de la mitad de los días', 2),
  OpcionRespuesta('Casi todos los días', 3),
];

const List<OpcionRespuesta> _frecuenciaMes = <OpcionRespuesta>[
  OpcionRespuesta('Nunca', 0),
  OpcionRespuesta('Casi nunca', 1),
  OpcionRespuesta('De vez en cuando', 2),
  OpcionRespuesta('A menudo', 3),
  OpcionRespuesta('Muy a menudo', 4),
];

const List<OpcionRespuesta> _acuerdo = <OpcionRespuesta>[
  OpcionRespuesta('Definitivamente de acuerdo', 0),
  OpcionRespuesta('Ligeramente de acuerdo', 1),
  OpcionRespuesta('Ligeramente en desacuerdo', 2),
  OpcionRespuesta('Definitivamente en desacuerdo', 3),
];

const List<OpcionRespuesta> _frecuencia6Meses = <OpcionRespuesta>[
  OpcionRespuesta('Nunca', 0),
  OpcionRespuesta('Rara vez', 1),
  OpcionRespuesta('Algunas veces', 2),
  OpcionRespuesta('Con frecuencia', 3),
  OpcionRespuesta('Muy frecuentemente', 4),
];

/// PHQ-9: depresion, ultimas 2 semanas.
const InstrumentoTest phq9 = InstrumentoTest(
  codigo: 'PHQ-9',
  nombre: 'PHQ-9',
  dominio: 'Depresión',
  instruccion:
      'Durante las últimas 2 semanas, ¿con qué frecuencia ha sentido '
      'molestias por los siguientes problemas?',
  fuente: 'PHQ9_Spanish for Colombia.pdf',
  opciones: _frecuencia14Dias,
  items: <ItemTest>[
    ItemTest('Poco interés o placer en hacer las cosas'),
    ItemTest('Sentirse desanimado/a, deprimido/a o sin esperanzas'),
    ItemTest(
      'Problemas para dormir o mantenerse el sueño o dormir demasiado',
    ),
    ItemTest('Sentirse cansado/a o con poca energía'),
    ItemTest('Sentir poco apetito o comer en exceso'),
    ItemTest(
      'Sentirse mal acerca de sí mismo o tener un sentimiento de fracaso o '
      'de abandono propio o de la familia',
    ),
    ItemTest(
      'Dificultad para concentrarse en diferentes actividades tales como '
      'leer el periódico o ver televisión',
    ),
    ItemTest(
      'Moverse o hablar tan despacio que otras personas lo han notado o '
      'bien, por el contrario, estar tan inquieto/a o intranquilo/a que se '
      'mueve mucho más de lo normal',
    ),
    ItemTest(
      'Pensamientos acerca de que sería mejor estar muerto/a o deseos de '
      'lastimarse de alguna forma',
    ),
  ],
);

/// GAD-7: ansiedad, ultimas 2 semanas.
const InstrumentoTest gad7 = InstrumentoTest(
  codigo: 'GAD-7',
  nombre: 'GAD-7',
  dominio: 'Ansiedad',
  instruccion:
      'Durante las últimas 2 semanas, ¿con qué frecuencia le han molestado '
      'los siguientes problemas?',
  fuente: 'GAD-7-spanish-pdf.pdf',
  opciones: <OpcionRespuesta>[
    OpcionRespuesta('De nada', 0),
    OpcionRespuesta('Varios días', 1),
    OpcionRespuesta('Más de la mitad de los días', 2),
    OpcionRespuesta('Casi todos los días', 3),
  ],
  items: <ItemTest>[
    ItemTest('Sentirse nervioso, ansioso o nervioso'),
    ItemTest('No poder detenerse o controlar la preocupación'),
    ItemTest('Preocuparse demasiado por cosas diferentes'),
    ItemTest('Dificultad para relajarse'),
    ItemTest('Ser tan inquieto que es difícil quedarse quieto'),
    ItemTest('Molestarse o irritarse con facilidad'),
    ItemTest('Sentir miedo, como si algo horrible pudiera suceder'),
  ],
);

/// PSS-14: estres percibido, ultimo mes. Items 4, 5, 6, 7, 9, 10 y 13 se
/// invierten, tal como indica el PDF.
const InstrumentoTest pss14 = InstrumentoTest(
  codigo: 'PSS-14',
  nombre: 'PSS-14',
  dominio: 'Estrés',
  instruccion:
      'Las preguntas hacen referencia a sus sentimientos y pensamientos '
      'durante el último mes. Indique cómo se ha sentido en cada situación.',
  fuente: 'Escala-de-Estres-Percibido.pdf',
  opciones: _frecuenciaMes,
  items: <ItemTest>[
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha estado afectado por algo que '
      'ha ocurrido inesperadamente?',
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia se ha sentido incapaz de '
      'controlar las cosas importantes en su vida?',
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia se ha sentido nervioso o '
      'estresado?',
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha manejado con éxito los '
      'pequeños problemas irritantes de la vida?',
      invertido: true,
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha sentido que ha afrontado '
      'efectivamente los cambios importantes que han estado ocurriendo en su '
      'vida?',
      invertido: true,
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha estado seguro sobre su '
      'capacidad para manejar sus problemas personales?',
      invertido: true,
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha sentido que las cosas le van '
      'bien?',
      invertido: true,
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha sentido que no podía '
      'afrontar todas las cosas que tenía que hacer?',
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha podido controlar las '
      'dificultades de su vida?',
      invertido: true,
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia se ha sentido que tenía todo '
      'bajo control?',
      invertido: true,
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha estado enfadado porque las '
      'cosas que le han ocurrido estaban fuera de su control?',
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha pensado sobre las cosas que '
      'le quedan por hacer?',
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha podido controlar la forma de '
      'pasar el tiempo?',
      invertido: true,
    ),
    ItemTest(
      'En el último mes, ¿con qué frecuencia ha sentido que las dificultades '
      'se acumulan tanto que no puede superarlas?',
    ),
  ],
);

/// AQ-10: espectro autista en adultos. Puntua 1 en los items 1, 7, 8 y 10 si
/// hay acuerdo, y en los items 2, 3, 4, 5, 6 y 9 si hay desacuerdo.
const InstrumentoTest aq10 = InstrumentoTest(
  codigo: 'AQ-10',
  nombre: 'AQ-10',
  dominio: 'Autismo',
  instruccion: 'Marque únicamente una opción por pregunta.',
  fuente: 'AQ10-Adult_Spanish.pdf',
  opciones: _acuerdo,
  items: <ItemTest>[
    ItemTest(
      'Con frecuencia percibo pequeños sonidos cuando los demás no lo hacen',
      opcionesConPunto: <int>{0, 1},
    ),
    ItemTest(
      'Usualmente me concentro en toda la película en lugar de pequeños '
      'detalles',
      opcionesConPunto: <int>{2, 3},
    ),
    ItemTest(
      'Se me facilita hacer más de una cosa a la vez',
      opcionesConPunto: <int>{2, 3},
    ),
    ItemTest(
      'Si hay una interrupción, puedo volver inmediatamente a donde estaba',
      opcionesConPunto: <int>{2, 3},
    ),
    ItemTest(
      'Se me facilita "leer entre líneas" cuando alguien me habla',
      opcionesConPunto: <int>{2, 3},
    ),
    ItemTest(
      'Puedo decir cuando alguien me está escuchando o cuando se está '
      'aburriendo',
      opcionesConPunto: <int>{2, 3},
    ),
    ItemTest(
      'Cuando estoy leyendo una historia, se me dificulta identificar las '
      'intenciones de los personajes',
      opcionesConPunto: <int>{0, 1},
    ),
    ItemTest(
      'Me gusta coleccionar información acerca de categorías de cosas '
      '(ejemplo: tipos de autos, de aves, de trenes, tipos de plantas, etc.)',
      opcionesConPunto: <int>{0, 1},
    ),
    ItemTest(
      'Se me facilita saber lo que alguien está pensando o sintiendo '
      'simplemente mirándole a la cara',
      opcionesConPunto: <int>{2, 3},
    ),
    ItemTest(
      'Se me dificulta distinguir las intenciones de la gente',
      opcionesConPunto: <int>{0, 1},
    ),
  ],
);

/// ASRS-V1.1: sintomas de TDAH en adultos, ultimos 6 meses.
const InstrumentoTest asrs18 = InstrumentoTest(
  codigo: 'ASRS-18',
  nombre: 'ASRS-18',
  dominio: 'TDA-TDAH',
  instruccion:
      'Mídase a sí mismo en cada criterio según cómo se ha sentido y '
      'comportado en los pasados seis meses.',
  fuente: 'TDA-TDAH.pdf (Anexo 1)',
  opciones: _frecuencia6Meses,
  items: <ItemTest>[
    ItemTest(
      'Con cuánta frecuencia tienes problemas para terminar los detalles '
      'finales de un proyecto, una vez que las partes más difíciles fueron '
      'concluidas?',
    ),
    ItemTest(
      'Con cuanta frecuencia tienes dificultad para tener las cosas en orden '
      'cuando tienes que hacer una tarea que requiere organización?',
    ),
    ItemTest(
      'Con cuánta frecuencia tienes problemas para recordar juntas de '
      'trabajo u otras obligaciones?',
    ),
    ItemTest(
      'Cuando tienes una tarea que requiere mucha concentración, con cuánta '
      'frecuencia evitas o retrasas empezarla?',
    ),
    ItemTest(
      'Con cuanta frecuencia mueves o retuerces tus manos o pies cuando estás '
      'sentado por mucho tiempo?',
    ),
    ItemTest(
      'Con cuanta frecuencia te sientes sobre-activo e impulsado a hacer '
      'cosas, como si te moviera un motor?',
    ),
    ItemTest(
      'Con cuanta frecuencia cometes errores por falta de cuidado cuando '
      'estás trabajando en un proyecto aburrido o difícil?',
    ),
    ItemTest(
      'Con cuanta frecuencia tienes dificultad para mantener atención cuando '
      'estás haciendo trabajos aburridos o repetitivos?',
    ),
    ItemTest(
      'Con cuánta frecuencia tienes dificultad para concentrarte en lo que '
      'la gente te dice, aún cuando estén hablando contigo directamente?',
    ),
    ItemTest(
      'Con cuanta frecuencia pierdes o tienes dificultad para encontrar '
      'cosas en la casa o en el trabajo?',
    ),
    ItemTest(
      'Con cuanta frecuencia te distraes por ruidos o actividades alrededor '
      'de ti?',
    ),
    ItemTest(
      'Con cuánta frecuencia te paras de tu asiento en juntas o en otras '
      'situaciones en las que se supone debes permanecer sentado?',
    ),
    ItemTest('Con cuánta frecuencia te sientes inquieto o nervioso?'),
    ItemTest(
      'Con cuanta frecuencia tienes dificultades para relajarte cuando '
      'tienes tiempo para ti?',
    ),
    ItemTest(
      'Con cuánta frecuencia sientes que hablas demasiado cuando estás en '
      'reuniones sociales?',
    ),
    ItemTest(
      'Cuando estás en una conversación, con cuánta frecuencia te descubres '
      'terminando las oraciones de la gente que está hablando, antes de que '
      'ellos terminen?',
    ),
    ItemTest(
      'Con cuánta frecuencia tienes dificultad para esperar tu turno en '
      'situaciones en que debes de hacerlo?',
    ),
    ItemTest(
      'Con cuanta frecuencia interrumpes a otros cuando están ocupados?',
    ),
  ],
);

/// Los cinco instrumentos, en el orden en que se muestran.
const List<InstrumentoTest> instrumentos = <InstrumentoTest>[
  phq9,
  gad7,
  pss14,
  asrs18,
  aq10,
];

InstrumentoTest? instrumentoPorCodigo(String? codigo) {
  for (final instrumento in instrumentos) {
    if (instrumento.codigo == codigo) return instrumento;
  }
  return null;
}
