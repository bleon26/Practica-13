import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/recurso_sensible.dart';
import '../widgets/dialogo_informativo.dart';

/// Resultado final del flujo, usado por la UI para decidir si usa el
/// hardware o el plan alternativo (degradación elegante).
enum ResultadoPermiso { concedido, limitado, denegado, bloqueado }

extension ResultadoPermisoX on ResultadoPermiso {
  bool get permitido => this == ResultadoPermiso.concedido || this == ResultadoPermiso.limitado;
}

/// Implementa el ciclo de vida de un Runtime Permission:
///
/// 1. Verificar estado   → `permission.status`
/// 2. Evaluar rationale  → `shouldShowRequestRationale` (rechazo previo)
/// 3. Diálogo educativo  → `mostrarDialogoInformativo`
/// 4. Prompt del sistema → `permission.request()`
/// 5. Manejar respuesta  → usar el hardware o guiar a Ajustes
///
/// Nunca vuelve a pedir automáticamente tras una negativa (anti-patrón
/// "bucle infinito"): solo se pide cuando el usuario toca la acción.
class PermissionFlow {
  static const _canal = MethodChannel('mx.edu.utxj.permisos_app/sdk');
  static int? _sdkCache;

  /// Versión de Android (API level). En iOS devuelve 0.
  static Future<int> androidSdk() async {
    if (!Platform.isAndroid) return 0;
    return _sdkCache ??= await _canal.invokeMethod<int>('sdkInt') ?? 0;
  }

  /// Resuelve el permiso real según la versión del SO.
  /// Android 13+ (API 33) usa READ_MEDIA_IMAGES granular; versiones
  /// anteriores usan READ_EXTERNAL_STORAGE (Permission.storage).
  static Future<Permission?> resolverPermiso(RecursoSensible recurso) async {
    if (recurso.permiso == Permission.photos && Platform.isAndroid) {
      return await androidSdk() >= 33 ? Permission.photos : Permission.storage;
    }
    return recurso.permiso;
  }

  /// Consulta el estado actual sin solicitar nada (para pintar la UI).
  static Future<PermissionStatus> estado(RecursoSensible recurso) async {
    final permiso = await resolverPermiso(recurso);
    if (permiso == null) return PermissionStatus.granted; // permiso normal
    return permiso.status;
  }

  static Future<ResultadoPermiso> solicitar(
    BuildContext context,
    RecursoSensible recurso, {
    /// false cuando la pantalla muestra su propio panel de alternativas.
    bool avisar = true,
  }) async {
    final permiso = await resolverPermiso(recurso);

    // Permisos normales (INTERNET): concedidos automáticamente al instalar.
    if (permiso == null) return ResultadoPermiso.concedido;

    // PASO 1 · Verificar estado actual (el usuario pudo revocarlo en Ajustes).
    final status = await permiso.status;
    if (status.isGranted) return ResultadoPermiso.concedido;
    if (status.isLimited) return ResultadoPermiso.limitado;
    if (status.isPermanentlyDenied || status.isRestricted) {
      if (avisar && context.mounted) gestionarRechazoPermiso(context, recurso);
      return ResultadoPermiso.bloqueado;
    }

    // PASO 2 · Evaluar rationale: ¿el usuario ya lo rechazó una vez?
    final rechazoPrevio =
        Platform.isAndroid ? await permiso.shouldShowRequestRationale : false;

    // PASO 3 · Diálogo educativo antes del prompt nativo.
    if (!context.mounted) return ResultadoPermiso.denegado;
    final continuar = await mostrarDialogoInformativo(
      context,
      recurso,
      rechazoPrevio: rechazoPrevio,
    );
    if (!continuar) return ResultadoPermiso.denegado;

    // PASO 4 · Prompt del sistema.
    final resultado = await permiso.request();

    // PASO 5 · Manejar respuesta.
    if (resultado.isGranted) return ResultadoPermiso.concedido;
    if (resultado.isLimited) return ResultadoPermiso.limitado;
    if (resultado.isPermanentlyDenied || resultado.isRestricted) {
      if (avisar && context.mounted) gestionarRechazoPermiso(context, recurso);
      return ResultadoPermiso.bloqueado;
    }
    // Rechazo temporal: se reintenta solo en la próxima acción del usuario.
    if (avisar && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Permiso de ${recurso.nombre} denegado. '
              'Alternativa: ${recurso.planAlternativo}',
            ),
          ),
        );
    }
    return ResultadoPermiso.denegado;
  }

  /// PASO 5 · Rechazo permanente: guiar al usuario a Ajustes.
  static void gestionarRechazoPermiso(BuildContext context, RecursoSensible recurso) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Text('Permiso de ${recurso.nombre} bloqueado. Habilítalo en Ajustes.'),
          action: SnackBarAction(
            label: 'Ajustes',
            onPressed: () => openAppSettings(),
          ),
        ),
      );
  }
}
