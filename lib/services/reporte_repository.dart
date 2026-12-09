import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/reporte.dart';

/// Almacenamiento local (Offline-First) de reportes y evidencias.
///
/// Todo se guarda en el directorio privado de la app, así que no se necesita
/// ningún permiso de almacenamiento.
class ReporteRepository {
  static Future<Directory> _base() => getApplicationDocumentsDirectory();

  static Future<File> _archivo() async => File('${(await _base()).path}/reportes.json');

  static Future<List<Reporte>> cargar() async {
    final f = await _archivo();
    if (!await f.exists()) return [];
    try {
      final datos = jsonDecode(await f.readAsString()) as List<dynamic>;
      return datos.map((e) => Reporte.fromJson(e as Map<String, dynamic>)).toList();
    } on FormatException {
      return [];
    }
  }

  static Future<void> _escribir(List<Reporte> reportes) async {
    final f = await _archivo();
    await f.writeAsString(jsonEncode(reportes.map((r) => r.toJson()).toList()));
  }

  /// Copia las fotos temporales (caché de image_picker) al directorio privado
  /// de la app para que no se pierdan cuando el sistema limpie la caché.
  static Future<List<String>> guardarEvidencias(String idReporte, List<String> temporales) async {
    final dir = Directory('${(await _base()).path}/evidencias');
    await dir.create(recursive: true);
    final rutas = <String>[];
    for (var i = 0; i < temporales.length; i++) {
      final origen = File(temporales[i]);
      final ext = origen.path.contains('.') ? origen.path.split('.').last : 'jpg';
      final destino = await origen.copy('${dir.path}/${idReporte}_$i.$ext');
      rutas.add(destino.path);
    }
    return rutas;
  }

  static Future<void> guardar(Reporte reporte) async {
    final reportes = await cargar();
    reportes.insert(0, reporte);
    await _escribir(reportes);
  }

  static Future<void> eliminar(Reporte reporte) async {
    final reportes = await cargar()
      ..removeWhere((r) => r.id == reporte.id);
    await _escribir(reportes);
    for (final ruta in reporte.evidencias) {
      final f = File(ruta);
      if (await f.exists()) await f.delete();
    }
  }
}
