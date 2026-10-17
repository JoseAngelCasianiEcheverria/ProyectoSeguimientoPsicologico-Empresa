import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_client.dart';

/// Por que fallo un intento de inicio de sesion.
///
/// No se devuelve un `String` suelto porque la pantalla tiene que diferenciar
/// tres cosas: credenciales malas, correo sin confirmar y problema de red. El
/// usuario actua distinto en cada caso.
enum FalloDeLogin {
  /// El correo no existe o la contrasena no coincide.
  ///
  /// Supabase devuelve `invalid_credentials` en los dos casos a proposito:
  /// decir "ese correo no existe" confirma que una persona esta registrada en
  /// la plataforma.
  credenciales,

  /// La cuenta existe pero el correo no esta confirmado.
  correoSinConfirmar,

  /// La contrasena existe pero esta en una lista de filtradas y la proteccion
  /// de Supabase la rechaza. Sale al activar la proteccion de contraseñas
  /// filtradas.
  contrasenaFiltrada,

  /// No se pudo contactar con el servidor.
  red,

  /// Cualquier otra cosa, incluida una sesion cerrada a mitad de camino.
  desconocido,
}

/// Resultado de un intento de inicio de sesion.
///
/// Es una union a proposito: `ok` y `error` nunca estan ambos puestos, y el
/// compilador obliga a revisar los dos casos.
class ResultadoLogin {
  const ResultadoLogin.ok()
      : fallo = null,
        mensaje = null;

  const ResultadoLogin.error(this.fallo, this.mensaje);

  final FalloDeLogin? fallo;
  final String? mensaje;

  bool get exito => fallo == null;

  /// Texto para mostrar en la pantalla de login.
  ///
  /// Se escribe aqui y no en el widget para que sea testeable sin montar la
  /// interfaz, y para que el mensaje sea el mismo en web, movil y escritorio.
  String get textoParaUsuario => mensaje ?? 'No pudimos iniciar sesion.';
}

/// Inicio y cierre de sesion contra Supabase Auth.
class AuthService {
  AuthService({SupabaseClient? cliente}) : _clienteExterno = cliente;

  final SupabaseClient? _clienteExterno;

  Future<SupabaseClient> get _cliente async =>
      _clienteExterno ?? AppSupabase.instance();

  /// Intenta iniciar sesion.
  ///
  /// No devuelve excepcion: cualquier fallo se traduce a [ResultadoLogin]. La
  /// pantalla de login no debería catchear errores de Supabase.
  Future<ResultadoLogin> iniciarSesion(String correo, String contrasena) async {
    final limpio = correo.trim().toLowerCase();
    if (limpio.isEmpty || contrasena.isEmpty) {
      return const ResultadoLogin.error(
        FalloDeLogin.credenciales,
        'Ingresa tu correo y tu contrasena.',
      );
    }

    try {
      final cliente = await _cliente;
      final resp = await cliente.auth.signInWithPassword(
        email: limpio,
        password: contrasena,
      );

      if (resp.session == null) {
        return const ResultadoLogin.error(
          FalloDeLogin.credenciales,
          'Correo o contrasena incorrectos.',
        );
      }
      return const ResultadoLogin.ok();
    } on AuthException catch (e) {
      return _traducir(e);
    } on AppConfigException {
      return const ResultadoLogin.error(
        FalloDeLogin.red,
        'La app no esta conectada a la base de datos. Falta el archivo .env.',
      );
    } catch (e) {
      return const ResultadoLogin.error(
        FalloDeLogin.red,
        'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.',
      );
    }
  }

  /// Traduce el error de Supabase a algo que una persona entienda.
  ///
  /// El mapeo vive aca y no en el widget porque es logica de negocio, y
  /// porque asi se puede probar sin montar pantallas.
  ResultadoLogin _traducir(AuthException e) {
    final codigo = e.code ?? '';
    final mensaje = e.message.toLowerCase();

    if (codigo == 'email_not_confirmed' || mensaje.contains('not confirmed')) {
      return const ResultadoLogin.error(
        FalloDeLogin.correoSinConfirmar,
        'Tu correo aun no esta confirmado. Revisa tu bandeja de entrada.',
      );
    }
    if (codigo == 'weak_password' ||
        mensaje.contains('weak') ||
        mensaje.contains('leaked') ||
        mensaje.contains('breached')) {
      return const ResultadoLogin.error(
        FalloDeLogin.contrasenaFiltrada,
        'Esa contrasena aparece en listas de filtradas. Cambiala por otra.',
      );
    }
    if (codigo == 'invalid_credentials' || mensaje.contains('invalid login')) {
      return const ResultadoLogin.error(
        FalloDeLogin.credenciales,
        'Correo o contrasena incorrectos.',
      );
    }
    if (_pareceSerRed(mensaje)) {
      return const ResultadoLogin.error(
        FalloDeLogin.red,
        'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.',
      );
    }
    return const ResultadoLogin.error(
      FalloDeLogin.desconocido,
      'No pudimos iniciar sesion. Intenta de nuevo.',
    );
  }

  bool _pareceSerRed(String mensaje) => mensaje.contains('socket') ||
      mensaje.contains('connection') ||
      mensaje.contains('failed to fetch') ||
      mensaje.contains('network') ||
      mensaje.contains('timeout');

  /// Cierra la sesion y limpia el cliente cacheado.
  Future<void> cerrarSesion() async {
    final cliente = await _cliente;
    await cliente.auth.signOut();
    AppSupabase.reset();
  }

  /// Id del usuario con sesion abierta, o `null` si no hay.
  ///
  /// Sin sesion devuelve `null` y no lanza: es el caso normal de una app
  /// recién abierta, no un error.
  Future<String?> idUsuarioActual() async {
    try {
      final cliente = await _cliente;
      return cliente.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }
}
