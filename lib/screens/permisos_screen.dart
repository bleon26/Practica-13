import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/recurso_sensible.dart';
import '../services/permission_flow.dart';

/// Estado de cada permiso de la matriz. Solo CONSULTA (no pide nada); los
/// permisos se piden desde el formulario, en el momento de usarlos.
class PermisosScreen extends StatefulWidget {
  const PermisosScreen({super.key});

  @override
  State<PermisosScreen> createState() => _PermisosScreenState();
}

class _PermisosScreenState extends State<PermisosScreen> with WidgetsBindingObserver {
  final Map<String, PermissionStatus> _estados = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refrescar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Revocación externa: al volver de Ajustes se vuelve a consultar.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refrescar();
  }

  Future<void> _refrescar() async {
    for (final r in Recursos.todos) {
      final s = await PermissionFlow.estado(r);
      if (!mounted) return;
      setState(() => _estados[r.id] = s);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Permisos de la app')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final r in Recursos.todos) _Tarjeta(recurso: r, estado: _estados[r.id]),
          Card(
            child: ListTile(
              leading: const Icon(Icons.photo_library, size: 32),
              title: const Text('Galería (Photo Picker)'),
              subtitle: const Text(
                'Sin permiso: el selector del sistema solo entrega las fotos que tú eliges.',
              ),
              trailing: _chip('No requiere', Colors.teal),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: openAppSettings,
            icon: const Icon(Icons.settings),
            label: const Text('Abrir Ajustes de la app'),
          ),
        ],
      ),
    );
  }
}

Widget _chip(String texto, Color color) => Chip(
      label: Text(texto, style: const TextStyle(color: Colors.white, fontSize: 12)),
      backgroundColor: color,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.recurso, required this.estado});
  final RecursoSensible recurso;
  final PermissionStatus? estado;

  @override
  Widget build(BuildContext context) {
    final normal = recurso.tipo == TipoPermiso.normal;
    final (String texto, Color color) = switch (estado) {
      _ when normal => ('Automático', Colors.teal),
      PermissionStatus.granted => ('Concedido', Colors.green),
      PermissionStatus.limited => ('Limitado', Colors.lightGreen),
      PermissionStatus.permanentlyDenied => ('Bloqueado', Colors.red),
      PermissionStatus.restricted => ('Restringido', Colors.red),
      PermissionStatus.denied => ('Sin conceder', Colors.orange),
      _ => ('…', Colors.grey),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(recurso.icono, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(recurso.funcion, style: Theme.of(context).textTheme.titleMedium),
                      Text('${recurso.permisoAndroid} · ${normal ? 'Normal' : 'Peligroso'}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                _chip(texto, color),
              ],
            ),
            const SizedBox(height: 8),
            Text('Alternativa: ${recurso.planAlternativo}',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
