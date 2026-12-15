import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/repositories/company_service.dart';

void main() {
  test('los codigos generados son distintos y cumplen el formato de la base',
      () {
    final codigos = List<String>.generate(20, (_) => generarCodigoEmpresa());

    expect(codigos.toSet().length, codigos.length);
    for (final codigo in codigos) {
      expect(RegExp(r'^[A-Z0-9-]{3,20}$').hasMatch(codigo), isTrue);
    }
  });
}
