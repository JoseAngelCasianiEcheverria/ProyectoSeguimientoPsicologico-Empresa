import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/supabase_client.dart';

/// Resultado de un inicio de sesion del portal de empresa.
class ResultadoLoginEmpresa {
  const ResultadoLoginEmpresa.exito() : mensaje = null;
  const ResultadoLoginEmpresa.error(this.mensaje);

  final String? mensaje;

  bool get exito => mensaje == null;
}

/// Resultado de crear una empresa y a su administrador.
class ResultadoRegistroEmpresa {
  const ResultadoRegistroEmpresa.exito(
    this.codigo, {
    this.requiereConfirmacion = false,
  }) : mensaje = null;

  const ResultadoRegistroEmpresa.error(this.mensaje)
      : codigo = '',
        requiereConfirmacion = false;

  final String? mensaje;
  final String codigo;
  final bool requiereConfirmacion;

  bool get exito => mensaje == null;
}

/// Genera un codigo unico con entropia, dentro del formato que exige la base:
/// `^[A-Z0-9-]{3,20}$`. El anio solo no distingue entre empresas.
String generarCodigoEmpresa() {
  final random = Random.secure();
  const alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final sufijo = List<int>.generate(
    8,
    (_) => alfabeto.codeUnitAt(random.nextInt(alfabeto.length)),
  );
  return 'EMP-${String.fromCharCodes(sufijo)}-${DateTime.now().year}';
}

/// Solicitud de alta de psicologo pendiente de revision.
class SolicitudPsicologo {
  const SolicitudPsicologo({
    required this.idUsuario,
    required this.nombre,
    this.titulo,
    this.colegiatura,
    this.codigoEmpresa,
  });

  final int idUsuario;
  final String nombre;
  final String? titulo;
  final String? colegiatura;
  final String? codigoEmpresa;
}

class EmpresaResumen {
  const EmpresaResumen({
    required this.id,
    required this.nombre,
    required this.codigo,
    required this.cantidad,
    this.descripcion = '',
    this.nit = '',
    this.sector = '',
    this.telefono = '',
    this.fechaRegistro,
  });

  final int id;
  final String nombre;
  final String codigo;
  final int cantidad;
  final String descripcion;
  final String nit;
  final String sector;
  final String telefono;
  final DateTime? fechaRegistro;
}

class TrabajadorEmpresa {
  const TrabajadorEmpresa({
    required this.id,
    required this.nombre,
    required this.puesto,
    required this.salario,
    this.idUsuario,
    this.email,
    this.estado = 'ACTIVO',
  });

  final int id;
  final int? idUsuario;
  final String nombre;
  final String? email;
  final String puesto;
  final double salario;
  final String estado;
}

class PsicologoParaNomina {
  const PsicologoParaNomina({
    required this.idUsuario,
    required this.nombre,
    required this.email,
    this.titulo,
    this.colegiatura,
  });

  final int idUsuario;
  final String nombre;
  final String? email;
  final String? titulo;
  final String? colegiatura;
}

double _salarioDesde(dynamic valor) =>
    valor is num ? valor.toDouble() : double.tryParse(valor.toString()) ?? 0;

int _enteroDesde(dynamic valor) =>
    valor is num ? valor.round() : int.tryParse(valor.toString()) ?? 0;

/// Servicio del portal de empresa contra Supabase.
///
/// El alta de psicologo la concede la base: la app solo muestra solicitudes y
/// llama a la RPC. No intenta cambiar roles ni escribir tablas directamente.
class CompanyService {
  CompanyService({SupabaseClient? cliente}) : _clienteExterno = cliente;

  final SupabaseClient? _clienteExterno;

  Future<SupabaseClient> get _cliente async =>
      _clienteExterno ?? AppSupabase.instance();

  Future<ResultadoLoginEmpresa> iniciarSesion(
    String correo,
    String contrasena,
  ) async {
    final limpio = correo.trim().toLowerCase();
    if (limpio.isEmpty || contrasena.isEmpty) {
      return const ResultadoLoginEmpresa.error(
        'Ingresa el correo y la contrasena.',
      );
    }
    if (!AppConfig.isConfigured) {
      return ResultadoLoginEmpresa.error(AppConfig.missingReason);
    }

    try {
      final cliente = await _cliente;
      await cliente.auth.signInWithPassword(
        email: limpio,
        password: contrasena,
      );
      final empresa = await cliente.rpc('mi_empresa_id');
      if (empresa is! int) {
        await cliente.auth.signOut();
        return const ResultadoLoginEmpresa.error(
          'Esta cuenta no pertenece a una empresa.',
        );
      }
      return const ResultadoLoginEmpresa.exito();
    } on AuthException catch (e) {
      final mensaje = e.message.toLowerCase();
      if (mensaje.contains('email not confirmed')) {
        return const ResultadoLoginEmpresa.error(
          'Tu correo aun no esta confirmado. Revisa tu bandeja de entrada.',
        );
      }
      if (mensaje.contains('invalid login') ||
          mensaje.contains('invalid credentials') ||
          mensaje.contains('user not found')) {
        return const ResultadoLoginEmpresa.error(
          'Correo o contrasena incorrectos. Si registraste la empresa con '
          'otro correo, usa ese. Si el correo ya existia, entra con la '
          'contrasena con la que se creo originalmente.',
        );
      }
      return ResultadoLoginEmpresa.error('No pudimos iniciar sesion: ${e.message}');
    } catch (_) {
      return const ResultadoLoginEmpresa.error(
        'No pudimos conectarnos. Revisa tu conexion e intenta de nuevo.',
      );
    }
  }

  /// Crea la cuenta del administrador. El trigger `crear_perfil_desde_auth`
  /// crea la empresa y el vinculo en la base cuando `tipo_cuenta` es EMPRESA,
  /// asi que no hay que llamar a ninguna RPC desde aqui.
  Future<ResultadoRegistroEmpresa> registrarEmpresa({
    required String codigo,
    required String nombre,
    required String nit,
    required String sector,
    required String telefono,
    required int cantidad,
    required String nombreAdmin,
    required String correoAdmin,
    required String contrasenaAdmin,
  }) async {
    if (!AppConfig.isConfigured) {
      return ResultadoRegistroEmpresa.error(AppConfig.missingReason);
    }

    try {
      final cliente = await _cliente;
      final respuesta = await cliente.auth.signUp(
        email: correoAdmin.trim().toLowerCase(),
        password: contrasenaAdmin,
        emailRedirectTo: kIsWeb ? Uri.base.origin : null,
        data: <String, dynamic>{
          'nombre': nombreAdmin.trim(),
          'telefono': telefono.trim(),
          'tipo_cuenta': 'EMPRESA',
          'empresa_codigo': codigo,
          'empresa_nombre': nombre.trim(),
          'nit': nit.trim(),
          'sector': sector.trim(),
          'licencias': cantidad.toString(),
        },
      );
      if (respuesta.user == null) {
        return const ResultadoRegistroEmpresa.error(
          'No pudimos crear la cuenta del administrador.',
        );
      }
      // La empresa la crea el trigger en la misma transaccion del signUp.
      // El codigo es el que mando la pantalla y guarda el trigger: leer la
      // tabla con el rol anon daria "permission denied".
      if (respuesta.session == null) {
        return ResultadoRegistroEmpresa.exito(
          codigo,
          requiereConfirmacion: true,
        );
      }
      return ResultadoRegistroEmpresa.exito(codigo);
    } on AuthException catch (e) {
      final mensaje = e.message.toLowerCase();
      if (mensaje.contains('already') || mensaje.contains('registered')) {
        return const ResultadoRegistroEmpresa.error(
          'Ya existe una cuenta con ese correo.',
        );
      }
      if (mensaje.contains('empresa_codigo') ||
          mensaje.contains('duplicate key')) {
        return const ResultadoRegistroEmpresa.error(
          'Ese código de empresa ya está en uso. cámbialo e intenta de nuevo.',
        );
      }
      return ResultadoRegistroEmpresa.error(
        'No pudimos crear la cuenta: ${e.message}',
      );
    } catch (e) {
      final mensaje = e.toString().toLowerCase();
      if (mensaje.contains('empresa_codigo') ||
          mensaje.contains('duplicate key')) {
        return const ResultadoRegistroEmpresa.error(
          'Ese código de empresa ya está en uso. cámbialo e intenta de nuevo.',
        );
      }
      return ResultadoRegistroEmpresa.error(
        'No pudimos registrar la empresa: $e',
      );
    }
  }

  Future<EmpresaResumen?> miEmpresa() async {
    final cliente = await _cliente;
    final id = await cliente.rpc('mi_empresa_id');
    if (id is! int) return null;
    final filas = await cliente
        .from('empresa')
        .select(
          'id_empresa, nombre, codigo, cantidad, descripcion, nit, sector, '
          'telefono_contacto, fecha_registro',
        )
        .eq('id_empresa', id)
        .limit(1);
    if (filas.isEmpty) return null;
    final fila = filas.first;
    return EmpresaResumen(
      id: fila['id_empresa'] as int,
      nombre: (fila['nombre'] as String?) ?? '',
      codigo: (fila['codigo'] as String?) ?? '',
      cantidad: (fila['cantidad'] as int?) ?? 0,
      descripcion: (fila['descripcion'] as String?) ?? '',
      nit: (fila['nit'] as String?) ?? '',
      sector: (fila['sector'] as String?) ?? '',
      telefono: (fila['telefono_contacto'] as String?) ?? '',
      fechaRegistro: DateTime.tryParse((fila['fecha_registro'] as String?) ?? ''),
    );
  }

  Future<List<TrabajadorEmpresa>> trabajadores() async {
    final cliente = await _cliente;
    final filas = await cliente.rpc('listar_trabajadores_empresa');
    final lista = (filas as List?) ?? const [];
    return lista
        .map(
          (f) => TrabajadorEmpresa(
            id: f['id_trabajador'] as int,
            idUsuario: f['id_usuario'] as int?,
            nombre: (f['nombre'] as String?) ?? '',
            email: f['email'] as String?,
            puesto: (f['puesto'] as String?) ?? '',
            salario: _salarioDesde(f['salario']),
            estado: (f['estado'] as String?) ?? 'ACTIVO',
          ),
        )
        .toList();
  }

  Future<List<PsicologoParaNomina>> psicologosParaNomina() async {
    final cliente = await _cliente;
    final filas = await cliente.rpc('listar_psicologos_para_nomina');
    final lista = (filas as List?) ?? const [];
    return lista
        .map(
          (f) => PsicologoParaNomina(
            idUsuario: f['id_usuario'] as int,
            nombre: (f['nombre'] as String?) ?? '',
            email: f['email'] as String?,
            titulo: f['titulo'] as String?,
            colegiatura: f['colegiatura'] as String?,
          ),
        )
        .toList();
  }

  Future<void> agregarTrabajador({
    required String nombre,
    required String email,
    required double salario,
    String puesto = 'EMPLEADO',
  }) async {
    final cliente = await _cliente;
    await cliente.rpc(
      'agregar_trabajador_empresa',
      params: {
        'p_nombre': nombre.trim(),
        'p_email': email.trim().toLowerCase(),
        'p_salario': salario,
        'p_puesto': puesto,
      },
    );
  }

  Future<void> actualizarSalario(int idTrabajador, double salario) async {
    final cliente = await _cliente;
    await cliente.rpc(
      'actualizar_salario_trabajador',
      params: {
        'p_id_trabajador': idTrabajador,
        'p_salario': salario,
      },
    );
  }

  Future<void> eliminarTrabajador(int idTrabajador) async {
    final cliente = await _cliente;
    await cliente.rpc(
      'eliminar_trabajador_empresa',
      params: {'p_id_trabajador': idTrabajador},
    );
  }

  Future<List<SolicitudPsicologo>> solicitudesPendientes() async {
    final empresa = await miEmpresa();
    if (empresa == null) return const [];
    final cliente = await _cliente;
    final filas = await cliente
        .from('solicitud_psicologo')
        .select(
          'id_usuario, nombre, titulo_profesional, numero_colegiatura, empresa_codigo',
        )
        .eq('estado', 'PENDIENTE')
        .eq('empresa_codigo', empresa.codigo)
        .order('fecha_solicitud');

    return filas
        .map(
          (f) => SolicitudPsicologo(
            idUsuario: f['id_usuario'] as int,
            nombre: (f['nombre'] as String?) ?? '',
            titulo: f['titulo_profesional'] as String?,
            colegiatura: f['numero_colegiatura'] as String?,
            codigoEmpresa: f['empresa_codigo'] as String?,
          ),
        )
        .toList();
  }

  /// Aprueba una solicitud. La base comprueba el permiso y la empresa.
  Future<void> aprobar(int idUsuario) async {
    final cliente = await _cliente;
    await cliente.rpc(
      'aprobar_solicitud_psicologo_empresa',
      params: {'p_id_usuario': idUsuario},
    );
  }

  /// Estado de aprobacion de la empresa. El motivo solo llega si fue rechazada.
  Future<({String estado, String? motivo})?> estadoEmpresa() async {
    final cliente = await _cliente;
    final id = await cliente.rpc('mi_empresa_id');
    if (id is! int) return null;
    final filas = await cliente
        .from('empresa')
        .select('estado, motivo_rechazo')
        .eq('id_empresa', id)
        .limit(1);
    if (filas.isEmpty) return null;
    final estado = (filas.first['estado'] as String?) ?? '';
    final motivo = filas.first['motivo_rechazo'] as String?;
    return (estado: estado, motivo: (motivo == null || motivo.isEmpty) ? null : motivo);
  }

  /// Activa o inactiva un empleado. La base valida permisos y licencias.
  Future<void> cambiarEstadoTrabajador(int idTrabajador, String estado) async {
    final cliente = await _cliente;
    await cliente.rpc(
      'cambiar_estado_trabajador',
      params: {'p_id_trabajador': idTrabajador, 'p_estado': estado},
    );
  }

  /// Conteo de citas completadas por psicologo. Nunca expone datos clinicos.
  Future<List<({int idPsicologo, String nombre, int total})>> pacientesAtendidos({
    DateTime? desde,
    DateTime? hasta,
  }) async {
    final fin = (hasta ?? DateTime.now()).toUtc();
    final inicio = (desde ?? fin.subtract(const Duration(days: 30))).toUtc();
    final cliente = await _cliente;
    final filas = await cliente.rpc(
      'pacientes_atendidos_por_psicologo',
      params: {'p_desde': inicio.toIso8601String(), 'p_hasta': fin.toIso8601String()},
    );
    final lista = (filas as List?) ?? const [];
    return lista
        .map(
          (f) => (
            idPsicologo: f['id_psicologo'] as int,
            nombre: (f['nombre'] as String?) ?? '',
            total: _enteroDesde(f['total']),
          ),
        )
        .toList();
  }

  /// Guarda horarios de un psicologo de la empresa. Sobrescribe los futuros.
  Future<void> guardarHorarios(
    int idPsicologo,
    List<({DateTime inicio, DateTime fin})> slots,
  ) async {
    final cliente = await _cliente;
    await cliente.rpc('guardar_disponibilidad_empresa', params: {
      'p_id_psicologo': idPsicologo,
      'p_slots': slots
          .map(
            (s) => <String, dynamic>{
              'inicio': s.inicio.toUtc().toIso8601String(),
              'fin': s.fin.toUtc().toIso8601String(),
            },
          )
          .toList(),
    });
  }

  static const _claveMantenerSesion = 'empresa.mantener_sesion';

  Future<void> guardarPreferenciaSesion(bool mantener) async {
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setBool(_claveMantenerSesion, mantener);
  }

  Future<bool> leerPreferenciaSesion() async {
    final preferencias = await SharedPreferences.getInstance();
    return preferencias.getBool(_claveMantenerSesion) ?? true;
  }

  Future<bool> sesionRestaurable() async {
    try {
      if (!await leerPreferenciaSesion()) {
        if (AppConfig.isConfigured) await (await _cliente).auth.signOut();
        return false;
      }
      if (!AppConfig.isConfigured) return false;
      final cliente = await _cliente;
      if (cliente.auth.currentSession == null) return false;
      final id = await cliente.rpc('mi_empresa_id');
      return id is int;
    } catch (_) {
      return false;
    }
  }

  Future<String?> correoAdmin() async {
    final cliente = await _cliente;
    return cliente.auth.currentUser?.email;
  }

  Future<void> cerrarSesion() => AppSupabase.signOut();
}
