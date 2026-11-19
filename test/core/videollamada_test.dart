import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/core/videollamada.dart';

void main() {
  test('la sala depende solo del id del psicologo', () {
    expect(enlaceVideollamada(19), 'https://meet.jit.si/mindjora-psicologo-19');
    expect(enlaceVideollamada(19), enlaceVideollamada(19));
    expect(enlaceVideollamada(19), isNot(enlaceVideollamada(20)));
  });
}
