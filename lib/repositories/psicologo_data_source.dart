import 'package:flutter/foundation.dart';

import '../models/alerta.dart';
import '../models/cita.dart';
import '../models/perfil_psicologo.dart';
import 'psicologo_repository.dart';

/// Error de la capa de datos, ya traducido a algo mostrable.
///
/// Sin esto, un `PostgrestException` crudo sube hasta la pantalla y el usuario
/// ve un mensaje tecnico.
class RepositoryException implements Exception {
  const RepositoryException(this.message, {this.esRed = false});

  final String message;

  /// `true` si el problema parece de conectividad o de sesion, no de la
  /// consulta. La UI puede ofrecer "reintentar" en ese caso.
  final bool esRed;

  @override
  String toString() => message;
}

/// Lo que la pantalla del psicologo necesita de la capa de datos.
///
/// Existe como interfaz y no se consume `PsicologoRepository` directo por dos
/// razones:
///
/// 1. Los tests no pueden pegarle a la red. Con una interfaz pueden inyectar
///    un doble y comprobar la pantalla sin Supabase.
/// 2. Permite cambiar de implementacion sin tocar la UI, por ejemplo un cache
///    local mas adelante.
abstract interface class PsicologoDataSource {
  /// Identificador del psicologo whose panel se esta mostrando.
  Future<int> idPsicologo();

  /// Nombre y datos del psicologo, para el encabezado.
  ///
  /// Se consulta porque el encabezado antes lo traia escrito en el widget.
  Future<PerfilPsicologo> perfil(int idPsicologo);

  /// Citas de la agenda.
  Future<List<Cita>> agenda(
    int idPsicologo, {
    DateTime? desde,
    DateTime? hasta,
    bool soloPendientes = false,
  });

  /// Alertas clinicas.
  Future<List<Alerta>> alertas(int idPsicologo, {bool soloAbiertas = true});
}

/// Resuelve que fuente de datos usa la app.
///
/// En produccion devuelve el repositorio real. En tests se inyecta un doble
/// con [override].
class PsicologoData {
  const PsicologoData._();

  static PsicologoDataSource? _override;

  static PsicologoDataSource resolver() =>
      _override ?? PsicologoRepository();

  /// Fuente de datos para los tests. `null` restaura la real.
  ///
  /// Es global a proposito: el login navega con `Navigator` y no hay forma de
  /// pasar un argumento por la cadena de rutas. Un global con metodo para
  /// limpiarlo es peor que un inyector limpio, pero es honesto sobre lo que
  /// hace y no deja estado colado entre tests si se limpia en `tearDown`.
  @visibleForTesting
  static set override(PsicologoDataSource? fuente) => _override = fuente;
}