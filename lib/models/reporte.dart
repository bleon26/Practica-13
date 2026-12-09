/// Reporte de incidencia levantado desde la app.
///
/// Cada dato tiene una vía automática (con permiso) y una manual (sin
/// permiso); `origenFolio` y `latitud`/`edificio` registran cuál se usó.
class Reporte {
  const Reporte({
    required this.id,
    required this.fecha,
    required this.folio,
    required this.origenFolio,
    required this.categoria,
    required this.observaciones,
    this.latitud,
    this.longitud,
    this.precisionMetros,
    this.ubicacionAproximada = false,
    this.edificio,
    this.evidencias = const [],
    this.descripcionEvidencia,
    this.responsableNombre,
    this.responsableContacto,
    this.responsableDeAgenda = false,
    this.sincronizado = false,
  });

  final String id;
  final DateTime fecha;
  final String folio;

  /// 'QR' si se escaneó con la cámara, 'Manual' si se tecleó.
  final String origenFolio;
  final String categoria;
  final String observaciones;

  /// Coordenadas GPS (nulas si el usuario no concedió ubicación).
  final double? latitud;
  final double? longitud;
  final double? precisionMetros;

  /// true si el usuario eligió "Ubicación aproximada" (Android 12+ / iOS 14+).
  final bool ubicacionAproximada;

  /// Edificio elegido manualmente (plan alternativo a GPS).
  final String? edificio;

  /// Rutas absolutas de las fotos de evidencia guardadas por la app.
  final List<String> evidencias;

  /// Descripción textual (plan alternativo si no hay fotos).
  final String? descripcionEvidencia;

  /// Responsable a notificar (de la agenda o capturado a mano).
  final String? responsableNombre;
  final String? responsableContacto;
  final bool responsableDeAgenda;

  /// Offline-First: se guarda local y queda pendiente de sincronizar.
  final bool sincronizado;

  bool get tieneGps => latitud != null && longitud != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fecha': fecha.toIso8601String(),
        'folio': folio,
        'origenFolio': origenFolio,
        'categoria': categoria,
        'observaciones': observaciones,
        'latitud': latitud,
        'longitud': longitud,
        'precisionMetros': precisionMetros,
        'ubicacionAproximada': ubicacionAproximada,
        'edificio': edificio,
        'evidencias': evidencias,
        'descripcionEvidencia': descripcionEvidencia,
        'responsableNombre': responsableNombre,
        'responsableContacto': responsableContacto,
        'responsableDeAgenda': responsableDeAgenda,
        'sincronizado': sincronizado,
      };

  factory Reporte.fromJson(Map<String, dynamic> j) => Reporte(
        id: j['id'] as String,
        fecha: DateTime.parse(j['fecha'] as String),
        folio: j['folio'] as String,
        origenFolio: j['origenFolio'] as String? ?? 'Manual',
        categoria: j['categoria'] as String,
        observaciones: j['observaciones'] as String,
        latitud: (j['latitud'] as num?)?.toDouble(),
        longitud: (j['longitud'] as num?)?.toDouble(),
        precisionMetros: (j['precisionMetros'] as num?)?.toDouble(),
        ubicacionAproximada: j['ubicacionAproximada'] as bool? ?? false,
        edificio: j['edificio'] as String?,
        evidencias: (j['evidencias'] as List<dynamic>? ?? []).cast<String>(),
        descripcionEvidencia: j['descripcionEvidencia'] as String?,
        responsableNombre: j['responsableNombre'] as String?,
        responsableContacto: j['responsableContacto'] as String?,
        responsableDeAgenda: j['responsableDeAgenda'] as bool? ?? false,
        sincronizado: j['sincronizado'] as bool? ?? false,
      );
}

/// Formato dd/mm/aaaa hh:mm sin dependencias extra.
String formatearFecha(DateTime f) {
  String d2(int n) => n.toString().padLeft(2, '0');
  return '${d2(f.day)}/${d2(f.month)}/${f.year} ${d2(f.hour)}:${d2(f.minute)}';
}
