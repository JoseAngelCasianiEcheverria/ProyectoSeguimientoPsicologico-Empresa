import 'package:flutter_test/flutter_test.dart';
import 'package:mindjora_clinica/core/almacenamiento_sesion.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pruebas del almacenamiento de la sesion.
///
/// En el entorno de pruebas no hay Keychain ni Keystore: el plugin seguro no
/// tiene plataforma registrada y su llamada falla. Eso es justo el caso que
/// importa: **el almacen seguro no puede dejar la app sin sesion**.
///
/// Lo que se comprueba es la degradacion: cuando el canal cifrado no
/// responde, la sesion se guarda igual en el almacenamiento de respaldo y el
/// ciclo completo (guardar, leer, borrar) funciona.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('guarda, lee y borra la sesion aunque el canal seguro falle',
      () async {
    final almacenamiento = AlmacenamientoSeguro(clave: 'prueba.sesion');
    await almacenamiento.initialize();

    expect(await almacenamiento.hasAccessToken(), isFalse);

    await almacenamiento.persistSession('token-de-prueba');
    expect(await almacenamiento.hasAccessToken(), isTrue);
    expect(await almacenamiento.accessToken(), 'token-de-prueba');

    await almacenamiento.removePersistedSession();
    expect(await almacenamiento.hasAccessToken(), isFalse);
    expect(await almacenamiento.accessToken(), isNull);
  });

  test('cada almacen usa su propia clave', () async {
    final uno = AlmacenamientoSeguro(clave: 'uno');
    final otro = AlmacenamientoSeguro(clave: 'otro');
    await uno.initialize();
    await otro.initialize();

    await uno.persistSession('token-uno');

    expect(await uno.accessToken(), 'token-uno');
    expect(await otro.accessToken(), isNull);
  });

  test('el verificador PKCE se guarda y se borra', () async {
    final pkce = AlmacenamientoSeguroPkce(clave: 'prueba.pkce');
    await pkce.setItem(key: 'verificador', value: 'abc123');

    expect(await pkce.getItem(key: 'verificador'), 'abc123');

    await pkce.removeItem(key: 'verificador');
    expect(await pkce.getItem(key: 'verificador'), isNull);
  });
}
