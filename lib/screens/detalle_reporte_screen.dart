import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/reporte.dart';
import '../services/reporte_repository.dart';

class DetalleReporteScreen extends StatelessWidget {
  const DetalleReporteScreen({super.key, required this.reporte});

  final Reporte reporte;

  Future<void> _eliminar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar reporte'),
        content: Text('¿Eliminar el reporte del folio ${reporte.folio} y sus evidencias?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok != true) return;
    await ReporteRepository.eliminar(reporte);
    if (context.mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    return Scaffold(
      appBar: AppBar(
        title: Text('Reporte ${r.folio}'),
        actions: [
          IconButton(
            tooltip: 'Eliminar',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _eliminar(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                _Dato(Icons.tag, 'Folio', '${r.folio}  (${r.origenFolio})'),
                _Dato(Icons.category, 'Categoría', r.categoria),
                _Dato(Icons.schedule, 'Fecha', formatearFecha(r.fecha)),
                _Dato(
                  Icons.location_on,
                  'Coordenadas GPS',
                  r.tieneGps
                      ? '${r.latitud!.toStringAsFixed(6)}, ${r.longitud!.toStringAsFixed(6)}\n'
                          '±${r.precisionMetros?.toStringAsFixed(0)} m · '
                          '${r.ubicacionAproximada ? 'Aproximada' : 'Precisa'}'
                      : 'No proporcionadas',
                ),
                _Dato(Icons.apartment, 'Edificio', r.edificio ?? 'No seleccionado'),
                _Dato(Icons.notes, 'Observaciones', r.observaciones),
                if (r.descripcionEvidencia != null)
                  _Dato(Icons.edit_note, 'Descripción de la evidencia', r.descripcionEvidencia!),
                _Dato(
                  Icons.person,
                  'Responsable a notificar',
                  r.responsableNombre == null
                      ? 'No indicado'
                      : '${r.responsableNombre}'
                          '${r.responsableContacto != null ? '\n${r.responsableContacto}' : ''}'
                          '${r.responsableDeAgenda ? '\n(de la agenda)' : '\n(captura manual)'}',
                ),
                _Dato(
                  r.sincronizado ? Icons.cloud_done : Icons.cloud_upload,
                  'Sincronización',
                  r.sincronizado ? 'Sincronizado' : 'Pendiente (guardado local, Offline-First)',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Evidencias (${r.evidencias.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (r.evidencias.isEmpty)
            const Text('Sin fotos de evidencia.')
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final ruta in r.evidencias)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(ruta),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: Colors.black12,
                        child: Icon(Icons.broken_image),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.titulo, this.valor);
  final IconData icono;
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icono),
      title: Text(titulo, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Text(valor, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}
