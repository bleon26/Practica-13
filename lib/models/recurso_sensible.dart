import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

/// Tipo de permiso según la arquitectura del sistema operativo.
enum TipoPermiso { normal, peligroso }

/// Describe un recurso sensible del dispositivo junto con su justificación
/// funcional y su plan alternativo (Matriz de Permisos).
class RecursoSensible {
  const RecursoSensible({
    required this.id,
    required this.nombre,
    required this.permisoAndroid,
    required this.icono,
    required this.funcion,
    required this.justificacion,
    required this.planAlternativo,
    required this.tituloDialogo,
    required this.mensajeDialogo,
    required this.permiso,
    this.tipo = TipoPermiso.peligroso,
  });

  final String id;
  final String nombre;
  final String permisoAndroid;
  final IconData icono;
  final String funcion;
  final String justificacion;
  final String planAlternativo;
  final String tituloDialogo;
  final String mensajeDialogo;
  final TipoPermiso tipo;

  /// Permiso de permission_handler. Nulo para permisos normales (INTERNET),
  /// que se otorgan automáticamente al instalar.
  final Permission? permiso;
}

/// Catálogo de recursos usados por el formulario de reporte (principio de
/// mínimo privilegio: solo lo que tiene una función real en el reporte).
class Recursos {
  static const camara = RecursoSensible(
    id: 'camara',
    nombre: 'Cámara',
    permisoAndroid: 'CAMERA',
    icono: Icons.qr_code_scanner,
    funcion: 'Escanear QR y tomar fotos de evidencia',
    justificacion:
        'Escaneo del código QR del equipo/aula para obtener el folio y captura de fotos de evidencia.',
    planAlternativo: 'Ingreso manual del folio; adjuntar foto desde la galería.',
    tituloDialogo: 'Acceso a Cámara Requerido',
    mensajeDialogo:
        'Necesitamos la cámara para escanear el código QR del equipo y para tomar fotos de evidencia. '
        'Solo se usa mientras tienes abierta esa función.',
    permiso: Permission.camera,
  );

  static const ubicacion = RecursoSensible(
    id: 'ubicacion',
    nombre: 'Ubicación (GPS)',
    permisoAndroid: 'ACCESS_FINE_LOCATION + ACCESS_COARSE_LOCATION',
    icono: Icons.my_location,
    funcion: 'Geolocalizar el reporte',
    justificacion: 'Adjuntar coordenadas al reporte para que mantenimiento ubique la incidencia.',
    planAlternativo: 'Selección manual del edificio en la lista del campus.',
    tituloDialogo: 'Acceso a Ubicación',
    mensajeDialogo:
        'Usamos tu ubicación solo en este momento, para indicar dónde ocurrió la incidencia. '
        'Puedes elegir "Aproximada" si no quieres compartir la ubicación exacta. Nunca se usa en segundo plano.',
    permiso: Permission.locationWhenInUse,
  );

  static const microfono = RecursoSensible(
    id: 'microfono',
    nombre: 'Micrófono',
    permisoAndroid: 'RECORD_AUDIO',
    icono: Icons.mic,
    funcion: 'Dictar observaciones',
    justificacion: 'Dictado por voz de las observaciones del reporte.',
    planAlternativo: 'Entrada por teclado.',
    tituloDialogo: 'Acceso al Micrófono',
    mensajeDialogo:
        'El micrófono permite dictar las observaciones del reporte en lugar de escribirlas. '
        'Solo escucha mientras el botón de dictado está activo.',
    permiso: Permission.microphone,
  );

  static const internet = RecursoSensible(
    id: 'internet',
    nombre: 'Internet',
    permisoAndroid: 'INTERNET',
    icono: Icons.cloud_sync,
    funcion: 'Sincronizar reportes',
    justificacion: 'Sincronización de los reportes con la API en la nube.',
    planAlternativo: 'Modo Offline-First: el reporte se guarda local y queda pendiente de sincronizar.',
    tituloDialogo: '',
    mensajeDialogo: '',
    tipo: TipoPermiso.normal,
    permiso: null,
  );

  static const peligrosos = [camara, ubicacion, microfono];
  static const todos = [...peligrosos, internet];
}
