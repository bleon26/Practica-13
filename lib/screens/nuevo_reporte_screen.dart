import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/recurso_sensible.dart';
import '../models/reporte.dart';
import '../services/permission_flow.dart';
import '../services/reporte_repository.dart';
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
/// Cada campo tiene vía automática (con permiso, pedido en el momento justo)
/// y vía manual siempre disponible, así el reporte se puede completar aunque
/// el usuario rechace todos los permisos.
class NuevoReporteScreen extends StatefulWidget {
  const NuevoReporteScreen({super.key});

  @override
  State<NuevoReporteScreen> createState() => _NuevoReporteScreenState();
}

class _NuevoReporteScreenState extends State<NuevoReporteScreen> {
  final _form = GlobalKey<FormState>();
  final _folio = TextEditingController();
  final _observaciones = TextEditingController();
  final _folioFocus = FocusNode();
  final _obsFocus = FocusNode();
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
  String _textoPrevioDictado = '';
  final List<String> _evidencias = [];

  @override
  void dispose() {
    _voz.stop();
    _folio.dispose();
    _observaciones.dispose();
    _folioFocus.dispose();
    _obsFocus.dispose();
    super.dispose();
  }

  void _aviso(String texto, {SnackBarAction? accion}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto), action: accion));
  }

  // ───────────────────────── QR (CAMERA) ─────────────────────────
  Future<void> _escanearQr() async {
    final r = await PermissionFlow.solicitar(context, Recursos.camara);
    if (!mounted) return;
    if (!r.permitido) {
      _folioFocus.requestFocus(); // plan alternativo: teclear folio
      return;
    }
    final valor = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (!mounted) return;
    if (valor == null) {
      _folioFocus.requestFocus();
      return;
    }
    setState(() {
      _folio.text = valor;
      _origenFolio = 'QR';
    });
    _aviso('Folio leído del QR: $valor');
  }

  // ───────────────────────── GPS (LOCATION) ─────────────────────────
  Future<void> _obtenerGps() async {
    final r = await PermissionFlow.solicitar(context, Recursos.ubicacion);
    if (!mounted) return;
    if (!r.permitido) return; // plan alternativo: lista de edificios (siempre visible)

    if (!await Geolocator.isLocationServiceEnabled()) {
      if (!mounted) return;
      _aviso(
        'El GPS del teléfono está apagado.',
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
    } catch (e) {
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
    final r = await PermissionFlow.solicitar(context, Recursos.microfono);
    if (!mounted) return;
    if (!r.permitido) {
      _obsFocus.requestFocus(); // plan alternativo: teclado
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
      _obsFocus.requestFocus();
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
  /// Foto con la cámara: requiere CAMERA. Si la app declara CAMERA y no está
  /// concedido, ACTION_IMAGE_CAPTURE lanza SecurityException, por eso se
  /// verifica SIEMPRE con el flujo antes de abrir la cámara.
  Future<void> _tomarFoto() async {
    if (_evidencias.length >= maxEvidencias) return;
    final r = await PermissionFlow.solicitar(context, Recursos.camara);
    if (!mounted || !r.permitido) return; // alternativa: galería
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

  /// Galería: usa el Photo Picker del sistema (Android 13+ / iOS 14+), que da
  /// acceso granular SOLO a las fotos elegidas y NO requiere permiso.
  Future<void> _desdeGaleria() async {
    final restantes = maxEvidencias - _evidencias.length;
    if (restantes <= 0) return;
    final fotos = await _picker.pickMultiImage(
      imageQuality: 70,
      maxWidth: 1600,
      limit: restantes > 1 ? restantes : null,
    );
    if (!mounted || fotos.isEmpty) return;
    setState(() => _evidencias.addAll(fotos.take(restantes).map((f) => f.path)));
  }

  // ───────────────────────── GUARDAR ─────────────────────────
  Future<void> _guardar() async {
    if (_escuchando) await _voz.stop();
    if (!_form.currentState!.validate()) return;
    if (_posicion == null && _edificio == null) {
      _aviso('Agrega la ubicación: usa el GPS o selecciona el edificio.');
      return;
    }
    setState(() => _guardando = true);
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final rutas = await ReporteRepository.guardarEvidencias(id, _evidencias);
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
            // 1. FOLIO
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

            // 2. UBICACIÓN
            const SizedBox(height: 24),
            Text('2. Ubicación', style: t.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: _buscandoGps
                    ? const SizedBox(
                        width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3))
                    : Icon(_posicion == null ? Icons.location_off : Icons.location_on),
                title: Text(_posicion == null
                    ? 'Sin coordenadas GPS'
                    : '${_posicion!.latitude.toStringAsFixed(6)}, '
                        '${_posicion!.longitude.toStringAsFixed(6)}'),
                subtitle: _posicion == null
                    ? const Text('Opcional si seleccionas el edificio')
                    : Text('Precisión ±${_posicion!.accuracy.toStringAsFixed(0)} m'
                        '${_aproximada ? ' · Ubicación aproximada' : ' · Ubicación precisa'}'),
                trailing: FilledButton.tonal(
                  onPressed: _buscandoGps ? null : _obtenerGps,
                  child: Text(_posicion == null ? 'Usar GPS' : 'Actualizar'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _edificio,
              decoration: const InputDecoration(
                labelText: 'Edificio / área (selección manual)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.apartment),
              ),
              items: [
                for (final e in edificios) DropdownMenuItem(value: e, child: Text(e)),
              ],
              onChanged: (v) => setState(() => _edificio = v),
            ),

            // 3. OBSERVACIONES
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

            // 4. EVIDENCIAS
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
