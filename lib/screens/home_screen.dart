import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/reporte.dart';
import '../services/reporte_repository.dart';
import 'detalle_reporte_screen.dart';
import 'nuevo_reporte_screen.dart';
import 'permisos_screen.dart';

/// Lista de reportes guardados. NO pide permisos al iniciar (anti-patrón
/// "avalancha"): cada permiso se pide dentro del formulario al usarse.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Reporte> _reportes = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final datos = await ReporteRepository.cargar();
    if (!mounted) return;
    setState(() {
      _reportes = datos;
      _cargando = false;
    });
  }

  Future<void> _nuevo() async {
    final reporte = await Navigator.push<Reporte>(
      context,
      MaterialPageRoute(builder: (_) => const NuevoReporteScreen()),
    );
    if (reporte == null || !mounted) return;
    await _cargar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Reporte ${reporte.folio} guardado. Pendiente de sincronizar.')),
    );
  }

  Future<void> _abrir(Reporte r) async {
    final eliminado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DetalleReporteScreen(reporte: r)),
    );
    if (eliminado == true) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes de Incidencias'),
        actions: [
          IconButton(
            tooltip: 'Permisos',
            icon: const Icon(Icons.privacy_tip_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PermisosScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevo,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo reporte'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _reportes.isEmpty
              ? const _Vacio()
              : RefreshIndicator(
                  onRefresh: _cargar,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                    itemCount: _reportes.length,
                    itemBuilder: (_, i) => _TarjetaReporte(
                      reporte: _reportes[i],
                      onTap: () => _abrir(_reportes[i]),
                    ),
                  ),
                ),
    );
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.assignment_outlined, size: 80, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text('Aún no hay reportes', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Toca "Nuevo reporte" para registrar una incidencia. '
              'Los permisos se piden solo cuando usas el QR, el GPS, el dictado o la cámara.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaReporte extends StatelessWidget {
  const _TarjetaReporte({required this.reporte, required this.onTap});
  final Reporte reporte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    final miniatura = r.evidencias.isNotEmpty
        ? ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(r.evidencias.first),
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 40),
            ),
          )
        : const SizedBox(width: 56, height: 56, child: Icon(Icons.assignment, size: 36));

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(8),
        leading: miniatura,
        title: Text('${r.folio} · ${r.categoria}', maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.observaciones, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                Text(formatearFecha(r.fecha), style: Theme.of(context).textTheme.bodySmall),
                if (r.tieneGps) const Icon(Icons.location_on, size: 14),
                if (r.origenFolio == 'QR') const Icon(Icons.qr_code, size: 14),
                if (r.evidencias.isNotEmpty)
                  Text('📷 ${r.evidencias.length}', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
        trailing: Icon(
          r.sincronizado ? Icons.cloud_done : Icons.cloud_upload_outlined,
          color: r.sincronizado ? Colors.green : Colors.orange,
        ),
      ),
    );
  }
}
