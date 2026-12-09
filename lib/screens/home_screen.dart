import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/recurso_sensible.dart';
import '../services/permission_flow.dart';
import 'funcion_screen.dart';

/// Pantalla principal: NO pide permisos al iniciar (anti-patrón "avalancha").
/// Solo muestra el estado de cada uno; se piden en el momento justo, cuando
/// el usuario toca la función que los necesita.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final Map<String, PermissionStatus> _estados = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refrescarEstados();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Revocación externa: al volver de Ajustes se vuelve a consultar el
  /// estado, evitando usar hardware sin permiso (SecurityException/crash).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refrescarEstados();
  }

  Future<void> _refrescarEstados() async {
    for (final r in Recursos.todos) {
      final s = await PermissionFlow.estado(r);
      if (!mounted) return;
      setState(() => _estados[r.id] = s);
    }
  }

  Future<void> _usar(RecursoSensible recurso) async {
    final resultado = await PermissionFlow.solicitar(context, recurso);
    await _refrescarEstados();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FuncionScreen(recurso: recurso, resultado: resultado),
      ),
    );
    _refrescarEstados();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reporte de Incidencias'),
        actions: [
          IconButton(
            tooltip: 'Ajustes de la app',
            icon: const Icon(Icons.settings),
            onPressed: openAppSettings,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refrescarEstados,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Text(
                'Cada función pide su permiso solo cuando la usas. '
                'Si lo rechazas, la app sigue funcionando con una alternativa.',
              ),
            ),
            for (final r in Recursos.todos)
              _TarjetaRecurso(
                recurso: r,
                estado: _estados[r.id],
                onUsar: () => _usar(r),
              ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRecurso extends StatelessWidget {
  const _TarjetaRecurso({required this.recurso, required this.estado, required this.onUsar});

  final RecursoSensible recurso;
  final PermissionStatus? estado;
  final VoidCallback onUsar;

  @override
  Widget build(BuildContext context) {
    final normal = recurso.tipo == TipoPermiso.normal;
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
                      Text(
                        '${recurso.permisoAndroid} · ${normal ? 'Normal' : 'Peligroso'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _ChipEstado(estado: estado, normal: normal),
              ],
            ),
            const SizedBox(height: 8),
            Text('Alternativa: ${recurso.planAlternativo}',
                style: Theme.of(context).textTheme.bodySmall),
            if (!normal)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(onPressed: onUsar, child: const Text('Usar')),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChipEstado extends StatelessWidget {
  const _ChipEstado({required this.estado, required this.normal});
  final PermissionStatus? estado;
  final bool normal;

  @override
  Widget build(BuildContext context) {
    final (String texto, Color color) = switch (estado) {
      _ when normal => ('Automático', Colors.teal),
      PermissionStatus.granted => ('Concedido', Colors.green),
      PermissionStatus.limited => ('Limitado', Colors.lightGreen),
      PermissionStatus.permanentlyDenied => ('Bloqueado', Colors.red),
      PermissionStatus.restricted => ('Restringido', Colors.red),
      PermissionStatus.denied => ('Sin conceder', Colors.orange),
      _ => ('…', Colors.grey),
    };
    return Chip(
      label: Text(texto, style: const TextStyle(color: Colors.white, fontSize: 12)),
      backgroundColor: color,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
