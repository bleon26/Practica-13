import 'dart:io';

import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/recurso_sensible.dart';
import '../models/reporte.dart';
import '../services/permission_flow.dart';
import '../services/reporte_repository.dart';
import '../widgets/opcion_alternativa.dart';
import 'qr_scanner_screen.dart';

const categorias = [
  'Equipo de cómputo',
  'Proyector / audio',
  'Mobiliario',
  'Eléctrico',
  'Plomería',
  'Limpieza',
  'Otro',
];

const edificios = [
  'Docencia I',
  'Docencia II',
  'Laboratorio de Cómputo',
  'Biblioteca',
  'Cafetería',
  'Rectoría',
];

const maxEvidencias = 5;

/// Formulario para levantar un reporte de incidencia.
///
/// Cada botón PIDE SU PERMISO en el momento de usarse (flujo de 5 pasos). Si
/// el usuario no lo concede, se le muestra un panel con la opción
/// alternativa, así el reporte siempre se puede completar.
class NuevoReporteScreen extends StatefulWidget {
  const NuevoReporteScreen({super.key});

  @override
  State<NuevoReporteScreen> createState() => _NuevoReporteScreenState();
}

class _NuevoReporteScreenState extends State<NuevoReporteScreen> {
  final _form = GlobalKey<FormState>();
  final _folio = TextEditingController();
  final _observaciones = TextEditingController();
  final _descEvidencia = TextEditingController();
  final _respNombre = TextEditingController();
  final _respContacto = TextEditingController();
  final _folioFocus = FocusNode();
  final _obsFocus = FocusNode();
  final _descFocus = FocusNode();
  final _respFocus = FocusNode();
  final _picker = ImagePicker();
  final _voz = SpeechToText();

  String _origenFolio = 'Manual';
  String? _categoria;
  String? _edificio;
  Position? _posicion;
  bool _aproximada = false;
  bool _buscandoGps = false;
  bool _escuchando = false;
  bool _guardando = false;
  bool _mostrarDescripcion = false;
  bool _respDeAgenda = false;
  String _textoPrevioDictado = '';
  final List<String> _evidencias = [];

  @override
  void dispose() {
    _voz.stop();
    for (final c in [_folio, _observaciones, _descEvidencia, _respNombre, _respContacto]) {
      c.dispose();
    }
    for (final f in [_folioFocus, _obsFocus, _descFocus, _respFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  void _aviso(String texto, {SnackBarAction? accion}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto), action: accion));
  }

  void _enfocar(FocusNode nodo) => Future.delayed(
        const Duration(milliseconds: 250),
        () => mounted ? nodo.requestFocus() : null,
      );

  // ───────────────────────── QR (CAMERA) ─────────────────────────
  Future<void> _escanearQr() async {
    final r = await PermissionFlow.solicitar(context, Recursos.camara, avisar: false);
    if (!mounted) return;
    if (!r.permitido) {
      await mostrarOpcionesAlternativas(
        context,
        recurso: Recursos.camara,
        resultado: r,
        opciones: [
          OpcionAlternativa(
            icono: Icons.keyboard,
            titulo: 'Escribir el folio manualmente',
            subtitulo: 'Viene impreso debajo del código QR',
            accion: () => _enfocar(_folioFocus),
          ),
        ],
      );
      return;
    }
    final valor = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (!mounted) return;
    if (valor == null) {
      _enfocar(_folioFocus);
      return;
    }
    setState(() {
      _folio.text = valor;
      _origenFolio = 'QR';
    });
    _aviso('Folio leído del QR: $valor');
  }

  // ───────────────────────── GPS (LOCATION) ─────────────────────────
  Future<void> _elegirEdificio() async {
    final elegido = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Selecciona el edificio en el campus',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ),
            for (final e in edificios)
              ListTile(
                leading: const Icon(Icons.apartment),
                title: Text(e),
                trailing: e == _edificio ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, e),
              ),
          ],
        ),
      ),
    );
    if (elegido != null && mounted) setState(() => _edificio = elegido);
  }

  Future<void> _obtenerGps() async {
    final r = await PermissionFlow.solicitar(context, Recursos.ubicacion, avisar: false);
    if (!mounted) return;
    if (!r.permitido) {
      await mostrarOpcionesAlternativas(
        context,
        recurso: Recursos.ubicacion,
        resultado: r,
        opciones: [
          OpcionAlternativa(
            icono: Icons.apartment,
            titulo: 'Seleccionar el edificio manualmente',
            subtitulo: 'Elige dónde ocurrió la incidencia',
            accion: _elegirEdificio,
          ),
        ],
      );
      return;
    }

    if (!await Geolocator.isLocationServiceEnabled()) {
      if (!mounted) return;
      _aviso(
        'El GPS del teléfono está apagado. Actívalo o selecciona el edificio.',
        accion: SnackBarAction(label: 'Activar', onPressed: Geolocator.openLocationSettings),
      );
      return;
    }

    setState(() => _buscandoGps = true);
    try {
      final precision = await Geolocator.getLocationAccuracy();
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 20),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (!mounted) return;
      if (pos == null) {
        _aviso('No se pudo obtener la ubicación. Selecciona el edificio manualmente.');
      } else {
        setState(() {
          _posicion = pos;
          _aproximada = precision == LocationAccuracyStatus.reduced;
        });
      }
    } catch (_) {
      // Permiso revocado entre la verificación y el uso: nunca crashear.
      if (mounted) _aviso('Ubicación no disponible. Selecciona el edificio manualmente.');
    } finally {
      if (mounted) setState(() => _buscandoGps = false);
    }
  }

  // ───────────────────────── DICTADO (RECORD_AUDIO) ─────────────────────────
  Future<void> _alternarDictado() async {
    if (_escuchando) {
      await _voz.stop();
      setState(() => _escuchando = false);
      return;
    }
    final r = await PermissionFlow.solicitar(context, Recursos.microfono, avisar: false);
    if (!mounted) return;
    if (!r.permitido) {
      await mostrarOpcionesAlternativas(
        context,
        recurso: Recursos.microfono,
        resultado: r,
        opciones: [
          OpcionAlternativa(
            icono: Icons.keyboard,
            titulo: 'Escribir las observaciones con el teclado',
            accion: () => _enfocar(_obsFocus),
          ),
        ],
      );
      return;
    }
    final disponible = await _voz.initialize(
      onStatus: (s) {
        if (mounted && (s == 'done' || s == 'notListening')) {
          setState(() => _escuchando = false);
        }
      },
      onError: (e) {
        if (mounted) setState(() => _escuchando = false);
      },
    );
    if (!mounted) return;
    if (!disponible) {
      _aviso('El reconocimiento de voz no está disponible. Escribe las observaciones.');
      _enfocar(_obsFocus);
      return;
    }
    final locale = await _voz.systemLocale();
    _textoPrevioDictado = _observaciones.text.trim();
    setState(() => _escuchando = true);
    await _voz.listen(
      onResult: (res) {
        final previo = _textoPrevioDictado;
        setState(() {
          _observaciones.text =
              previo.isEmpty ? res.recognizedWords : '$previo ${res.recognizedWords}';
        });
      },
      listenOptions: SpeechListenOptions(
        localeId: locale?.localeId,
        partialResults: true,
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  // ───────────────────────── EVIDENCIAS ─────────────────────────
  void _describirEvidencia() {
    setState(() => _mostrarDescripcion = true);
    _enfocar(_descFocus);
  }

  /// Foto con la cámara: requiere CAMERA. Si la app declara CAMERA y no está
  /// concedido, ACTION_IMAGE_CAPTURE lanza SecurityException, por eso se
  /// verifica SIEMPRE con el flujo antes de abrir la cámara.
  Future<void> _tomarFoto() async {
    if (_evidencias.length >= maxEvidencias) return;
    final r = await PermissionFlow.solicitar(context, Recursos.camara, avisar: false);
    if (!mounted) return;
    if (!r.permitido) {
      await mostrarOpcionesAlternativas(
        context,
        recurso: Recursos.camara,
        resultado: r,
        opciones: [
          OpcionAlternativa(
            icono: Icons.photo_library,
            titulo: 'Adjuntar una foto de la galería',
            accion: _desdeGaleria,
          ),
          OpcionAlternativa(
            icono: Icons.edit_note,
            titulo: 'Describir la evidencia por texto',
            accion: _describirEvidencia,
          ),
        ],
      );
      return;
    }
    try {
      final foto = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1600,
      );
      if (foto != null && mounted) setState(() => _evidencias.add(foto.path));
    } catch (_) {
      if (mounted) _aviso('No se pudo abrir la cámara. Adjunta la foto desde la galería.');
    }
  }

  /// Galería: pide READ_MEDIA_IMAGES (Android 13+) o READ_EXTERNAL_STORAGE
  /// (Android ≤ 12). En Android 14+ el usuario puede conceder acceso
  /// limitado ("Seleccionar fotos"), que también se acepta.
  Future<void> _desdeGaleria() async {
    final restantes = maxEvidencias - _evidencias.length;
    if (restantes <= 0) return;
    final r = await PermissionFlow.solicitar(context, Recursos.multimedia, avisar: false);
    if (!mounted) return;
    if (!r.permitido) {
      await mostrarOpcionesAlternativas(
        context,
        recurso: Recursos.multimedia,
        resultado: r,
        opciones: [
          OpcionAlternativa(
            icono: Icons.photo_camera,
            titulo: 'Tomar la foto con la cámara',
            accion: _tomarFoto,
          ),
          OpcionAlternativa(
            icono: Icons.edit_note,
            titulo: 'Describir la evidencia por texto',
            subtitulo: 'Enviar el reporte sin foto',
            accion: _describirEvidencia,
          ),
        ],
      );
      return;
    }
    try {
      final fotos = await _picker.pickMultiImage(
        imageQuality: 70,
        maxWidth: 1600,
        limit: restantes > 1 ? restantes : null,
      );
      if (!mounted || fotos.isEmpty) return;
      setState(() => _evidencias.addAll(fotos.take(restantes).map((f) => f.path)));
    } catch (_) {
      if (mounted) _aviso('No se pudo abrir la galería. Describe la evidencia por texto.');
    }
  }

  // ───────────────────────── RESPONSABLE (READ_CONTACTS) ─────────────────────────
  Future<void> _elegirContacto() async {
    final r = await PermissionFlow.solicitar(context, Recursos.contactos, avisar: false);
    if (!mounted) return;
    if (!r.permitido) {
      await mostrarOpcionesAlternativas(
        context,
        recurso: Recursos.contactos,
        resultado: r,
        opciones: [
          OpcionAlternativa(
            icono: Icons.person_add_alt,
            titulo: 'Escribir nombre y teléfono/correo',
            accion: () => _enfocar(_respFocus),
          ),
        ],
      );
      return;
    }
    List<Contact> contactos;
    try {
      contactos = await FlutterContacts.getAll(
        properties: {ContactProperty.phone, ContactProperty.email},
      );
    } catch (_) {
      if (mounted) _aviso('No se pudo leer la agenda. Escribe los datos del responsable.');
      _enfocar(_respFocus);
      return;
    }
    if (!mounted) return;
    contactos = contactos.where((c) => (c.displayName ?? '').trim().isNotEmpty).toList()
      ..sort((a, b) => a.displayName!.toLowerCase().compareTo(b.displayName!.toLowerCase()));
    final elegido = await showModalBottomSheet<Contact>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SelectorContacto(contactos: contactos),
    );
    if (elegido == null || !mounted) return;
    final dato = elegido.emails.isNotEmpty
        ? elegido.emails.first.address
        : (elegido.phones.isNotEmpty ? elegido.phones.first.number : '');
    setState(() {
      _respNombre.text = elegido.displayName ?? '';
      _respContacto.text = dato;
      _respDeAgenda = true;
    });
  }

  // ───────────────────────── GUARDAR ─────────────────────────
  Future<void> _guardar() async {
    if (_escuchando) await _voz.stop();
    if (!mounted || !_form.currentState!.validate()) return;
    if (_posicion == null && _edificio == null) {
      await mostrarOpcionesAlternativas(
        context,
        recurso: Recursos.ubicacion,
        resultado: ResultadoPermiso.denegado,
        opciones: [
          OpcionAlternativa(
              icono: Icons.my_location, titulo: 'Usar el GPS', accion: _obtenerGps),
          OpcionAlternativa(
              icono: Icons.apartment,
              titulo: 'Seleccionar el edificio manualmente',
              accion: _elegirEdificio),
        ],
      );
      return;
    }
    setState(() => _guardando = true);
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final rutas = await ReporteRepository.guardarEvidencias(id, _evidencias);
    String? limpio(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final reporte = Reporte(
      id: id,
      fecha: DateTime.now(),
      folio: _folio.text.trim(),
      origenFolio: _origenFolio,
      categoria: _categoria!,
      observaciones: _observaciones.text.trim(),
      latitud: _posicion?.latitude,
      longitud: _posicion?.longitude,
      precisionMetros: _posicion?.accuracy,
      ubicacionAproximada: _aproximada,
      edificio: _edificio,
      evidencias: rutas,
      descripcionEvidencia: limpio(_descEvidencia),
      responsableNombre: limpio(_respNombre),
      responsableContacto: limpio(_respContacto),
      responsableDeAgenda: _respDeAgenda,
    );
    await ReporteRepository.guardar(reporte);
    if (!mounted) return;
    Navigator.pop(context, reporte);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo reporte')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. FOLIO ───────────────────────────────
            Text('1. Equipo / folio', style: t.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _folio,
              focusNode: _folioFocus,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => _origenFolio = 'Manual',
              decoration: InputDecoration(
                labelText: 'Folio del equipo',
                hintText: 'Escanea el QR o escríbelo',
                border: const OutlineInputBorder(),
                helperText: _origenFolio == 'QR' ? 'Leído desde código QR' : null,
                suffixIcon: IconButton(
                  tooltip: 'Escanear QR',
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: _escanearQr,
                ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'El folio es obligatorio' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _categoria,
              decoration: const InputDecoration(
                labelText: 'Categoría',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in categorias) DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _categoria = v),
              validator: (v) => v == null ? 'Selecciona una categoría' : null,
            ),

            // 2. UBICACIÓN ───────────────────────────────
            const SizedBox(height: 24),
            Text('2. Ubicación', style: t.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: _buscandoGps
                        ? const SizedBox(
                            width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3))
                        : Icon(_posicion == null ? Icons.location_off : Icons.location_on),
                    title: Text(_posicion == null
                        ? 'Sin coordenadas GPS'
                        : '${_posicion!.latitude.toStringAsFixed(6)}, '
                            '${_posicion!.longitude.toStringAsFixed(6)}'),
                    subtitle: _posicion == null
                        ? null
                        : Text('Precisión ±${_posicion!.accuracy.toStringAsFixed(0)} m'
                            '${_aproximada ? ' · Ubicación aproximada' : ' · Ubicación precisa'}'),
                    trailing: FilledButton.tonal(
                      onPressed: _buscandoGps ? null : _obtenerGps,
                      child: Text(_posicion == null ? 'Usar GPS' : 'Actualizar'),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.apartment),
                    title: Text(_edificio ?? 'Edificio no seleccionado'),
                    subtitle: const Text('Selección manual'),
                    trailing: TextButton(
                      onPressed: _elegirEdificio,
                      child: Text(_edificio == null ? 'Elegir' : 'Cambiar'),
                    ),
                  ),
                ],
              ),
            ),

            // 3. OBSERVACIONES ───────────────────────────────
            const SizedBox(height: 24),
            Text('3. Observaciones', style: t.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _observaciones,
              focusNode: _obsFocus,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: 'Describe la incidencia',
                hintText: 'Escribe o toca el micrófono para dictar',
                border: const OutlineInputBorder(),
                helperText: _escuchando ? 'Escuchando… toca el micrófono para detener' : null,
                suffixIcon: IconButton(
                  tooltip: 'Dictar',
                  icon: Icon(_escuchando ? Icons.stop_circle : Icons.mic,
                      color: _escuchando ? Colors.red : null),
                  onPressed: _alternarDictado,
                ),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 5) ? 'Describe la incidencia (mín. 5 caracteres)' : null,
            ),

            // 4. EVIDENCIAS ───────────────────────────────
            const SizedBox(height: 24),
            Text('4. Evidencias (${_evidencias.length}/$maxEvidencias)', style: t.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _evidencias.length >= maxEvidencias ? null : _tomarFoto,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Tomar foto'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _evidencias.length >= maxEvidencias ? null : _desdeGaleria,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galería'),
                  ),
                ),
              ],
            ),
            if (_evidencias.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _evidencias.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(File(_evidencias[i]),
                            width: 96, height: 96, fit: BoxFit.cover),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          iconSize: 16,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _evidencias.removeAt(i)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_mostrarDescripcion) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _descEvidencia,
                focusNode: _descFocus,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Descripción de la evidencia (sin foto)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.edit_note),
                ),
              ),
            ] else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _describirEvidencia,
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Describir evidencia por texto'),
                ),
              ),

            // 5. RESPONSABLE ───────────────────────────────
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: Text('5. Responsable a notificar', style: t.titleMedium)),
                FilledButton.tonalIcon(
                  onPressed: _elegirContacto,
                  icon: const Icon(Icons.contacts),
                  label: const Text('Contactos'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _respNombre,
              focusNode: _respFocus,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _respDeAgenda = false,
              decoration: InputDecoration(
                labelText: 'Nombre del responsable (opcional)',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.person),
                helperText: _respDeAgenda ? 'Elegido de la agenda' : null,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _respContacto,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => _respDeAgenda = false,
              decoration: const InputDecoration(
                labelText: 'Teléfono o correo',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.alternate_email),
              ),
            ),

            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: const Text('Guardar reporte'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Lista de contactos con búsqueda (solo se abre con READ_CONTACTS concedido).
class _SelectorContacto extends StatefulWidget {
  const _SelectorContacto({required this.contactos});
  final List<Contact> contactos;

  @override
  State<_SelectorContacto> createState() => _SelectorContactoState();
}

class _SelectorContactoState extends State<_SelectorContacto> {
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    final lista = widget.contactos
        .where((c) => c.displayName!.toLowerCase().contains(_filtro.toLowerCase()))
        .toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: false,
              decoration: const InputDecoration(
                hintText: 'Buscar responsable',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _filtro = v),
            ),
          ),
          Expanded(
            child: lista.isEmpty
                ? const Center(child: Text('No hay contactos'))
                : ListView.builder(
                    itemCount: lista.length,
                    itemBuilder: (_, i) {
                      final c = lista[i];
                      final sub = c.emails.isNotEmpty
                          ? c.emails.first.address
                          : (c.phones.isNotEmpty ? c.phones.first.number : 'Sin datos');
                      return ListTile(
                        leading: CircleAvatar(child: Text(c.displayName!.characters.first)),
                        title: Text(c.displayName!),
                        subtitle: Text(sub),
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
