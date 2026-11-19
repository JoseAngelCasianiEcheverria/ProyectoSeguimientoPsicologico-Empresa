import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Guarda la sesion de Supabase en el almacen seguro del sistema.
///
/// ## Por que
///
/// `supabase_flutter` persiste la sesion en `SharedPreferences` por defecto.
/// En Android e iOS eso es un archivo de texto plano dentro del sandbox de la
/// app: con el dispositivo rooteado, con una copia de seguridad del sistema o
/// con `adb backup`, el token de refresco sale sin descifrar.
///
/// En movil se usa el Keychain (iOS) y el Keystore de Android mediante
/// `flutter_secure_storage`, que cifra con AES-GCM y envuelve la clave con
/// RSA-OAEP.
///
/// ## En web
///
/// El navegador no tiene un almacen cifrado por aplicacion: la
/// implementacion web del plugin guarda la clave de descifrado junto a los
/// datos, asi que no aporta nada. Ahi se usa el almacen por defecto del
/// navegador y la proteccion la da la CSP del `index.html`.
///
/// ## Degradacion
///
/// Si el almacen seguro no responde (keystore roto, dispositivo corporativo
/// bloqueado), se sigue con el de respaldo. Es peor que el ideal, pero deja
/// la app usable en vez de dejarla sin sesion.
class AlmacenamientoSeguro implements LocalStorage {
  AlmacenamientoSeguro({this.clave = 'supabase.sesion'});

  /// Clave con la que se guarda el token de la sesion.
  final String clave;

  static const FlutterSecureStorage _seguro = FlutterSecureStorage();

  bool _disponible = true;

  /// `true` cuando se puede usar el almacen cifrado del sistema.
  bool get _usarSeguro => !kIsWeb && _disponible;

  late final SharedPreferencesLocalStorage _respaldo =
      SharedPreferencesLocalStorage(persistSessionKey: clave);

  @override
  Future<void> initialize() async {
    if (!kIsWeb) {
      try {
        await _seguro.read(key: clave);
      } catch (_) {
        // Sin keystore disponible se cae al almacenamiento de respaldo. Hay
        // que inicializarlo en ese momento: si no, su acceso diferido falla
        // con un error de inicializacion tardia.
        _disponible = false;
      }
    }
    if (!_usarSeguro) {
      await _respaldo.initialize();
    }
  }

  @override
  Future<bool> hasAccessToken() async => (await accessToken()) != null;

  @override
  Future<String?> accessToken() async {
    if (_usarSeguro) return _seguro.read(key: clave);
    return _respaldo.accessToken();
  }

  @override
  Future<void> removePersistedSession() async {
    if (_usarSeguro) {
      await _seguro.delete(key: clave);
      return;
    }
    await _respaldo.removePersistedSession();
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    if (_usarSeguro) {
      await _seguro.write(key: clave, value: persistSessionString);
      return;
    }
    await _respaldo.persistSession(persistSessionString);
  }
}

/// Almacena el verificador del flujo PKCE en el mismo sitio seguro.
///
/// El verificador es, en la practica, una segunda credencial: con el par
/// (`verificador`, `reto`) se puede completar un inicio de sesion sin
/// contraseña. `supabase_flutter` lo deja por defecto en
/// `SharedPreferences`.
///
/// Solo se usa en los flujos con enlace (OAuth, magic link). El login con
/// contraseña no pasa por aqui.
class AlmacenamientoSeguroPkce extends GotrueAsyncStorage {
  AlmacenamientoSeguroPkce({this.clave = 'supabase.pkce'});

  final String clave;

  static const FlutterSecureStorage _seguro = FlutterSecureStorage();

  bool _disponible = true;

  bool get _usarSeguro => !kIsWeb && _disponible;

  late final SharedPreferencesGotrueAsyncStorage _respaldo =
      SharedPreferencesGotrueAsyncStorage();

  @override
  Future<String?> getItem({required String key}) async {
    if (_usarSeguro) return _seguro.read(key: '$clave.$key');
    return _respaldo.getItem(key: key);
  }

  @override
  Future<void> setItem({required String key, required String value}) async {
    if (_usarSeguro) {
      try {
        await _seguro.write(key: '$clave.$key', value: value);
        return;
      } catch (_) {
        _disponible = false;
      }
    }
    await _respaldo.setItem(key: key, value: value);
  }

  @override
  Future<void> removeItem({required String key}) async {
    if (_usarSeguro) {
      try {
        await _seguro.delete(key: '$clave.$key');
        return;
      } catch (_) {
        _disponible = false;
      }
    }
    await _respaldo.removeItem(key: key);
  }
}
