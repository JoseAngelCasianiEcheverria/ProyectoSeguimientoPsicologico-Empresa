import 'package:flutter/foundation.dart';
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

  /// La cuenta existe y la contrasena es correcta, pero no es de un
  /// psicologo. Sin esta comprobacion cualquier paciente entraba al portal
  /// clinico y solo veia una pantalla vacia.
  rolNoAutorizado,

  /// La cuenta es correcta pero el alta de psicologo todavia no ha sido
  /// validada. No es lo mismo que no tener acceso: hay que decirlo.
  pendienteDeValidacion,

  /// Cualquier otra cosa, incluida una sesion cerrada a mitad de camino.
  desconocido,
}

/// Resultado de un intento de registro.
///
/// Un registro puede terminar en tres estados: cuenta creada con sesion,
/// cuenta creada pendiente de confirmar el correo, o error.
class ResultadoRegistro {
  const ResultadoRegistro.exito({
    required this.requiereConfirmacion,
    this.pendienteDeValidacion = false,
  }) : mensaje = null;

  const ResultadoRegistro.error(this.mensaje)
    : requiereConfirmacion = false,
      pendienteDeValidacion = false;

  /// `true` cuando Supabase creo la cuenta pero exige confirmar el correo
  /// antes de abrir sesion.
  final bool requiereConfirmacion;

  /// `true` cuando la cuenta quedo como solicitud de alta y todavia no
  /// puede entrar al portal de psicologos.
  final bool pendienteDeValidacion;

  /// Texto para mostrar, o `null` si el registro salio bien.
  final String? mensaje;

  bool get exito => mensaje == null;
}

class ResultadoCodigoEmpresa {
  const ResultadoCodigoEmpresa.valido(this.codigo, this.nombre)
      : valido = true,
        mensaje = null;

  const ResultadoCodigoEmpresa.error(this.mensaje)
      : valido = false,
        codigo = '',
        nombre = '';

  final bool valido;
  final String codigo;
  final String nombre;
  final String? mensaje;
}

/// Resultado de un intento de inicio de sesion.
///
/// Es una union a proposito: `ok` y `error` nunca estan ambos puestos, y el
/// compilador obliga a revisar los dos casos.
class ResultadoLogin {
  const ResultadoLogin.ok() : fallo = null, mensaje = null;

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

  Future<ResultadoCodigoEmpresa> verificarCodigoEmpresa(String codigo) async {
    final texto = codigo.trim().toUpperCase();
    if (texto.isEmpty) {
      return const ResultadoCodigoEmpresa.error(
        'Ingresa el código de tu empresa o clínica.',
      );
    }
    try {
      final cliente = await _cliente;
      final filas = await cliente.rpc(
        'verificar_codigo_empresa',
        params: {'p_codigo': texto},
      );
      final lista = (filas as List?) ?? const [];
      if (lista.isEmpty) {
        return ResultadoCodigoEmpresa.error(
          'No encontramos una empresa con el código $texto.',
        );
      }
      final fila = lista.first as Map;
      return ResultadoCodigoEmpresa.valido(
        (fila['codigo'] as String?) ?? texto,
        (fila['nombre'] as String?) ?? '',
      );
    } catch (_) {
      return const ResultadoCodigoEmpresa.error(
        'No pudimos verificar el código. Revisa tu conexión.',
      );
    }
  }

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

  /// Inicia sesion y comprueba que la cuenta sea de un psicologo.
  ///
  /// La autenticacion sola no alcanza: un paciente tambien tiene credenciales
  /// validas. Si el rol no es `PSICOLOGO` se cierra la sesion recien abierta y
  /// se devuelve [FalloDeLogin.rolNoAutorizado].
  Future<ResultadoLogin> iniciarSesionComoPsicologo(
    String correo,
    String contrasena,
  ) async {
    final resultado = await iniciarSesion(correo, contrasena);
    if (!resultado.exito) return resultado;

    if (await rolActual() == 'PSICOLOGO') return resultado;

    // No es un psicologo, pero puede tener el alta en curso. La diferencia
    // importa: "no tienes acceso" y "todavia no te validamos" no son el
    // mismo mensaje.
    if (await solicitudPendiente()) {
      await cerrarSesion();
      return const ResultadoLogin.error(
        FalloDeLogin.pendienteDeValidacion,
        'Tu solicitud de alta esta pendiente de validacion. Te avisaremos '
        'cuando este aprobada.',
      );
    }

    await cerrarSesion();
    return const ResultadoLogin.error(
      FalloDeLogin.rolNoAutorizado,
      'Esta cuenta no tiene acceso al portal de psicologos.',
    );
  }

  /// `true` si la cuenta tiene una solicitud de alta de psicologo en curso.
  ///
  /// El rol lo concede la base, no el cliente: una cuenta nueva nace como
  /// `PACIENTE` y se sube a `PSICOLOGO` cuando alguien valida la
  /// colegiatura. Sin esta comprobacion, un alta en curso se veria como
  /// "no tienes acceso" y el profesional creeria que fallo el registro.
  Future<bool> solicitudPendiente() async {
    try {
      final cliente = await _cliente;
      final idUsuario = await cliente.rpc('mi_usuario_id');
      if (idUsuario is! int) return false;

      final fila = await cliente
          .from('solicitud_psicologo')
          .select('id_solicitud')
          .eq('id_usuario', idUsuario)
          .eq('estado', 'PENDIENTE')
          .maybeSingle();
      return fila != null;
    } catch (_) {
      return false;
    }
  }

  /// `true` si hay una sesion guardada y la cuenta sigue siendo psicologo.
  ///
  /// Se usa al arrancar para no pedir credenciales otra vez. No cierra sesion
  /// cuando la comprobacion falla por red: quitarla obligaria a un login que
  /// tampoco puede completarse sin conexion.
  Future<bool> haySesionDePsicologo() async {
    final cliente = await _cliente;
    if (cliente.auth.currentSession == null) return false;
    return await rolActual() == 'PSICOLOGO';
  }

  /// Rol del usuario con sesion abierta, o `null` si no hay perfil.
  ///
  /// `mi_rol()` es `SECURITY DEFINER` y solo devuelve la fila propia, asi que
  /// no expone roles ajenos. Se atrapa el error a proposito: un perfil
  /// incompleto debe tratarse como "sin acceso", no tumbar el login.
  Future<String?> rolActual() async {
    try {
      final cliente = await _cliente;
      final rol = await cliente.rpc('mi_rol');
      return rol is String ? rol : null;
    } catch (_) {
      return null;
    }
  }

  /// Crea la cuenta de un psicologo.
  ///
  /// El perfil en `usuario` y la solicitud de alta los crea un trigger de la
  /// base (migraciones `20261019000013` y `20261019000014`), no esta
  /// funcion. Los datos viajan en `raw_user_meta_data` para que el trigger
  /// los lea en la misma transaccion del alta. Si el trigger falla, tampoco
  /// queda la cuenta.
  ///
  /// El alta no concede el rol de psicologo: deja una solicitud pendiente.
  /// La promocion la hace `public.aprobar_solicitud_psicologo()`.
  Future<ResultadoRegistro> registrarPsicologo({
    required String nombre,
    required String correo,
    required String contrasena,
    required String titulo,
    required String colegiatura,
    required String telefono,
    String? codigoEmpresa,
    List<String> enfoques = const <String>[],
  }) async {
    final limpio = correo.trim().toLowerCase();
    final codigo = codigoEmpresa?.trim().toUpperCase();

    try {
      final cliente = await _cliente;
      final resp = await cliente.auth.signUp(
        email: limpio,
        password: contrasena,
        data: <String, dynamic>{
          // `tipo_cuenta` es una PETICION, no una concesion. El rol lo
          // concede la base: la cuenta nace como PACIENTE y queda como
          // solicitud pendiente de la validacion de la colegiatura.
          'tipo_cuenta': 'PSICOLOGO',
          'nombre': nombre.trim(),
          'titulo_profesional': titulo.trim(),
          'numero_colegiatura': colegiatura.trim(),
          'telefono': telefono.trim(),
          'enfoques': enfoques,
          if (codigo != null && codigo.isNotEmpty) 'empresa_codigo': codigo,
        },
      );

      if (resp.user == null) {
        return const ResultadoRegistro.error(
          'No pudimos crear la cuenta. Intenta de nuevo.',
        );
      }
      return ResultadoRegistro.exito(
        requiereConfirmacion: resp.session == null,
        pendienteDeValidacion: true,
      );
    } on AuthException catch (e) {
      return _traducirRegistro(e);
    } on AppConfigException {
      return const ResultadoRegistro.error(
        'La app no esta conectada a la base de datos. Falta el archivo .env.',
      );
    } catch (_) {
      return const ResultadoRegistro.error(
        'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.',
      );
    }
  }

  /// Traduce el error de Supabase al registrar.
  ///
  /// Un fallo del trigger llega como "Database error saving new user". No se
  /// muestra el texto crudo: se le dice al usuario que revise el codigo de
  /// empresa, que es la unica validacion de negocio del alta.
  ResultadoRegistro _traducirRegistro(AuthException e) {
    final codigo = e.code ?? '';
    final mensaje = e.message.toLowerCase();

    if (codigo == 'user_already_exists' ||
        mensaje.contains('already registered') ||
        mensaje.contains('already been registered')) {
      return const ResultadoRegistro.error(
        'Ya existe una cuenta con ese correo. Inicia sesion.',
      );
    }
    if (codigo == 'weak_password' ||
        mensaje.contains('weak') ||
        mensaje.contains('leaked') ||
        mensaje.contains('breached')) {
      return const ResultadoRegistro.error(
        'Esa contrasena aparece en listas de filtradas. Usa otra.',
      );
    }
    if (codigo == 'over_email_send_rate_limit' ||
        mensaje.contains('rate limit')) {
      return const ResultadoRegistro.error(
        'Demasiados intentos. Espera unos minutos e intenta de nuevo.',
      );
    }
    if (mensaje.contains('database error')) {
      return const ResultadoRegistro.error(
        'No se pudo crear el perfil. Revisa el codigo de empresa.',
      );
    }
    if (_pareceSerRed(mensaje)) {
      return const ResultadoRegistro.error(
        'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.',
      );
    }
    return const ResultadoRegistro.error(
      'No pudimos crear la cuenta. Intenta de nuevo.',
    );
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

  bool _pareceSerRed(String mensaje) =>
      mensaje.contains('socket') ||
      mensaje.contains('connection') ||
      mensaje.contains('failed to fetch') ||
      mensaje.contains('network') ||
      mensaje.contains('timeout');

  /// Envia el correo de recuperacion de acceso.
  ///
  /// Devuelve `null` si Supabase acepto la solicitud o el texto para mostrar
  /// si fallo. Nunca revela si el correo existe: Supabase responde igual en
  /// ambos casos y ese silencio es deliberado.
  ///
  /// En web el enlace vuelve al origen actual. En movil/escritorio Supabase usa
  /// el Site URL configurado, por eso se documenta como pendiente la deep link.
  Future<String?> recuperarAcceso(String correo) async {
    final limpio = correo.trim().toLowerCase();
    if (limpio.isEmpty) return 'Escribe tu correo profesional.';

    try {
      final cliente = await _cliente;
      await cliente.auth.resetPasswordForEmail(
        limpio,
        redirectTo: kIsWeb ? Uri.base.origin : null,
      );
      return null;
    } on AuthException catch (e) {
      final mensaje = e.message.toLowerCase();
      if ((e.code ?? '') == 'over_email_send_rate_limit' ||
          mensaje.contains('rate limit')) {
        return 'Demasiados intentos. Espera unos minutos e intenta de nuevo.';
      }
      if (_pareceSerRed(mensaje)) {
        return 'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.';
      }
      return 'No pudimos enviar el correo. Intenta de nuevo.';
    } on AppConfigException {
      return 'La app no esta conectada a la base de datos.';
    } catch (_) {
      return 'No pudimos enviar el correo. Intenta de nuevo.';
    }
  }

  /// Cierra la sesion y limpia el cliente cacheado.
  Future<void> cerrarSesion() async {
    final cliente = await _cliente;
    await cliente.auth.signOut();
    AppSupabase.reset();
  }

  /// Cambia la contrasena de la cuenta con sesion abierta.
  ///
  /// Antes de escribir, se vuelve a autenticar con la contrasena actual: sin
  /// eso, una sesion abierta en un equipo ajeno podria cambiar la clave sin
  /// conocer la anterior. Ese segundo login renueva la sesion, que es lo que
  /// la app quiere de todos modos.
  ///
  /// Devuelve `null` si salio bien o el texto para mostrar si fallo. No lanza:
  /// la pantalla no tiene por que traducir errores de Supabase.
  Future<String?> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    try {
      final cliente = await _cliente;
      final email = cliente.auth.currentUser?.email;
      if (email == null) {
        return 'No hay una sesion activa. Vuelve a iniciar sesion.';
      }

      try {
        await cliente.auth.signInWithPassword(
          email: email,
          password: actual,
        );
      } on AuthException catch (e) {
        if ((e.code ?? '') == 'invalid_credentials' ||
            e.message.toLowerCase().contains('invalid login')) {
          return 'La contrasena actual no coincide.';
        }
        return 'No pudimos verificar tu contrasena. Intenta de nuevo.';
      }

      await cliente.auth.updateUser(UserAttributes(password: nueva));
      return null;
    } on AuthException catch (e) {
      final codigo = e.code ?? '';
      final mensaje = e.message.toLowerCase();
      if (codigo == 'weak_password' ||
          mensaje.contains('weak') ||
          mensaje.contains('leaked') ||
          mensaje.contains('breached')) {
        return 'Esa contrasena aparece en listas de filtradas. Usa otra.';
      }
      if (codigo == 'same_password') {
        return 'La contrasena nueva tiene que ser distinta de la actual.';
      }
      if (_pareceSerRed(mensaje)) {
        return 'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.';
      }
      return 'No pudimos cambiar la contrasena. Intenta de nuevo.';
    } on AppConfigException {
      return 'La app no esta conectada a la base de datos.';
    } catch (_) {
      return 'No pudimos cambiar la contrasena. Intenta de nuevo.';
    }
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
