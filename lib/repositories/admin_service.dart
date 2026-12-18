import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/supabase_client.dart';

class ResultadoLoginAdmin {
  const ResultadoLoginAdmin.exito() : mensaje = null;
  const ResultadoLoginAdmin.error(this.mensaje);

  final String? mensaje;

  bool get exito => mensaje == null;
}

class SolicitudPsicologoPendiente {
  const SolicitudPsicologoPendiente({
    required this.idUsuario,
    required this.nombre,
    this.titulo,
    this.colegiatura,
  });

  final int idUsuario;
  final String nombre;
  final String? titulo;
  final String? colegiatura;
}

class SolicitudEmpresaPendiente {
  const SolicitudEmpresaPendiente({
    required this.id,
    required this.nombre,
    this.nit,
    this.codigo,
    this.cantidad,
  });

  final int id;
  final String nombre;
  final String? nit;
  final String? codigo;
  final int? cantidad;
}

class AdminService {
  AdminService({SupabaseClient? cliente}) : _clienteExterno = cliente;

  final SupabaseClient? _clienteExterno;

  Future<SupabaseClient> get _cliente async =>
      _clienteExterno ?? AppSupabase.instance();

  Future<ResultadoLoginAdmin> iniciarSesion(
    String correo,
    String contrasena,
  ) async {
    final limpio = correo.trim().toLowerCase();
    if (limpio.isEmpty || contrasena.isEmpty) {
      return const ResultadoLoginAdmin.error(
        'Ingresa el correo y la contraseña.',
      );
    }
    if (!AppConfig.isConfigured) {
      return ResultadoLoginAdmin.error(AppConfig.missingReason);
    }

    try {
      final cliente = await _cliente;
      final respuesta = await cliente.auth.signInWithPassword(
        email: limpio,
        password: contrasena,
      );
      if (respuesta.session == null) {
        return const ResultadoLoginAdmin.error('No se pudo iniciar la sesión.');
      }

      bool esAdministrador;
      try {
        esAdministrador = await cliente.rpc('es_administrador') == true;
      } catch (_) {
        await cliente.auth.signOut();
        return const ResultadoLoginAdmin.error(
          'No pudimos verificar los permisos de administrador.',
        );
      }
      if (!esAdministrador) {
        await cliente.auth.signOut();
        return const ResultadoLoginAdmin.error(
          'Esta cuenta no tiene permisos de administrador.',
        );
      }
      return const ResultadoLoginAdmin.exito();
    } on AuthException catch (e) {
      final mensaje = e.message.toLowerCase();
      if (mensaje.contains('email not confirmed')) {
        return const ResultadoLoginAdmin.error(
          'Tu correo aún no está confirmado. Revisa tu bandeja de entrada.',
        );
      }
      if (mensaje.contains('invalid login') ||
          mensaje.contains('invalid credentials') ||
          mensaje.contains('user not found')) {
        return const ResultadoLoginAdmin.error(
          'Correo o contraseña incorrectos.',
        );
      }
      return ResultadoLoginAdmin.error(
        'No pudimos iniciar sesión: ${e.message}',
      );
    } catch (_) {
      return const ResultadoLoginAdmin.error(
        'No pudimos conectarnos. Revisa tu conexión e intenta de nuevo.',
      );
    }
  }

  Future<bool> sesionEsAdministrador() async {
    try {
      final cliente = await _cliente;
      if (cliente.auth.currentSession == null) return false;
      return await cliente.rpc('es_administrador') == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> sesionRestaurable() async {
    final esAdmin = await sesionEsAdministrador();
    if (esAdmin) return true;
    try {
      await (await _cliente).auth.signOut();
    } catch (_) {
      // Si no se puede limpiar, el siguiente login sigue validando el rol.
    }
    return false;
  }

  Future<List<SolicitudPsicologoPendiente>> solicitudesPendientes() async {
    final cliente = await _cliente;
    final filas = await cliente
        .from('solicitud_psicologo')
        .select('id_usuario, nombre, titulo_profesional, numero_colegiatura')
        .eq('estado', 'PENDIENTE')
        .order('fecha_solicitud');

    return filas
        .map(
          (fila) => SolicitudPsicologoPendiente(
            idUsuario: fila['id_usuario'] as int,
            nombre: (fila['nombre'] as String?) ?? '',
            titulo: fila['titulo_profesional'] as String?,
            colegiatura: fila['numero_colegiatura'] as String?,
          ),
        )
        .toList();
  }

  Future<void> aprobarSolicitud(int idUsuario) async {
    final cliente = await _cliente;
    await cliente.rpc(
      'aprobar_solicitud_psicologo',
      params: {'p_id_usuario': idUsuario},
    );
  }

  Future<List<SolicitudEmpresaPendiente>> empresasPendientes() async {
    final cliente = await _cliente;
    final filas = await cliente
        .from('empresa')
        .select('id_empresa, nombre, nit, codigo, cantidad, fecha_registro')
        .eq('estado', 'PENDIENTE')
        .order('fecha_registro');
    return filas
        .map(
          (f) => SolicitudEmpresaPendiente(
            id: f['id_empresa'] as int,
            nombre: (f['nombre'] as String?) ?? '',
            nit: f['nit'] as String?,
            codigo: f['codigo'] as String?,
            cantidad: (f['cantidad'] as num?)?.toInt(),
          ),
        )
        .toList();
  }

  Future<void> aprobarEmpresa(
    int idEmpresa,
    bool aprobar, {
    String? motivo,
  }) async {
    final cliente = await _cliente;
    await cliente.rpc('aprobar_empresa', params: {
      'p_id_empresa': idEmpresa,
      'p_aprobar': aprobar,
      'p_motivo': motivo,
    });
  }

  Future<void> cerrarSesion() => AppSupabase.signOut();
}
