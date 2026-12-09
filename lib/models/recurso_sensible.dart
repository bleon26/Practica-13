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

/// Catálogo de recursos usados por la app (principio de mínimo privilegio:
/// solo lo que tiene una función real dentro del reporte de incidencias).
class Recursos {
  static const camara = RecursoSensible(
    id: 'camara',
    nombre: 'Cámara',
    permisoAndroid: 'CAMERA',
    icono: Icons.qr_code_scanner,
    funcion: 'Escanear QR del activo',
    justificacion: 'Escaneo del código QR del equipo o aula para identificar el folio del reporte.',
    planAlternativo: 'Ingreso manual del folio.',
    tituloDialogo: 'Acceso a Cámara Requerido',
    mensajeDialogo:
        'Necesitamos la cámara para escanear el código QR del equipo y llenar el folio automáticamente. '
        'Solo se usa mientras la pantalla de escaneo está abierta y no se guardan fotos.',
    permiso: Permission.camera,
  );

  static const ubicacion = RecursoSensible(
    id: 'ubicacion',
    nombre: 'Ubicación (GPS)',
    permisoAndroid: 'ACCESS_FINE_LOCATION + ACCESS_COARSE_LOCATION',
    icono: Icons.location_on,
    funcion: 'Geolocalizar el reporte',
    justificacion: 'Adjuntar coordenadas al reporte para que mantenimiento encuentre el lugar de la incidencia.',
    planAlternativo: 'Selección manual del edificio en un mapa/lista.',
    tituloDialogo: 'Acceso a Ubicación',
    mensajeDialogo:
        'Usamos tu ubicación solo al crear el reporte, para indicar dónde ocurrió la incidencia. '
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
        'Solo graba mientras mantienes activo el botón de dictado.',
    permiso: Permission.microphone,
  );

  static const multimedia = RecursoSensible(
    id: 'multimedia',
    nombre: 'Multimedia (Galería)',
    permisoAndroid: 'READ_MEDIA_IMAGES (API 33+) / READ_EXTERNAL_STORAGE (≤ API 32)',
    icono: Icons.photo_library,
    funcion: 'Adjuntar fotos de evidencia',
    justificacion: 'Adjuntar fotografías existentes como evidencia visual de la incidencia.',
    planAlternativo: 'Enviar el reporte sin foto (descripción textual).',
    tituloDialogo: 'Acceso a tus Fotos',
    mensajeDialogo:
        'Necesitamos acceso a tus imágenes para que puedas adjuntar una foto de evidencia. '
        'En Android 14+ puedes elegir solo algunas fotos (acceso granular).',
    permiso: Permission.photos,
  );

  static const contactos = RecursoSensible(
    id: 'contactos',
    nombre: 'Contactos',
    permisoAndroid: 'READ_CONTACTS',
    icono: Icons.contacts,
    funcion: 'Notificar a un responsable',
    justificacion: 'Seleccionar de la agenda al responsable del área para notificarle el reporte.',
    planAlternativo: 'Captura manual del nombre y correo.',
    tituloDialogo: 'Acceso a Contactos',
    mensajeDialogo:
        'Leeremos tu agenda solo para que elijas al responsable que recibirá el aviso. '
        'No subimos ni almacenamos tus contactos.',
    permiso: Permission.contacts,
  );

  static const internet = RecursoSensible(
    id: 'internet',
    nombre: 'Internet',
    permisoAndroid: 'INTERNET',
    icono: Icons.cloud_sync,
    funcion: 'Sincronizar reportes',
    justificacion: 'Sincronización de los reportes con la API en la nube.',
    planAlternativo: 'Modo Offline-First local (se guarda y sincroniza después).',
    tituloDialogo: '',
    mensajeDialogo: '',
    tipo: TipoPermiso.normal,
    permiso: null,
  );

  static const peligrosos = [camara, ubicacion, microfono, multimedia, contactos];
  static const todos = [...peligrosos, internet];
}
