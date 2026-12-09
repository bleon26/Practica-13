import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/recurso_sensible.dart';
import '../services/permission_flow.dart';

class OpcionAlternativa {
  const OpcionAlternativa({
    required this.icono,
    required this.titulo,
    required this.accion,
    this.subtitulo,
  });

  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final VoidCallback accion;
}

/// PASO 5 · Degradación elegante.
///
/// Cuando el usuario NO concede un permiso (lo rechaza, toca "Ahora no" o
/// está bloqueado) se le muestra otra forma de completar el dato, para que
/// la app nunca se quede bloqueada. Si el permiso está bloqueado de forma
/// permanente, también se ofrece ir a Ajustes (openAppSettings).
Future<void> mostrarOpcionesAlternativas(
  BuildContext context, {
  required RecursoSensible recurso,
  required ResultadoPermiso resultado,
  required List<OpcionAlternativa> opciones,
}) async {
  final bloqueado = resultado == ResultadoPermiso.bloqueado;
  final elegida = await showModalBottomSheet<VoidCallback>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    bloqueado ? Icons.block : Icons.alt_route,
                    color: bloqueado
                        ? Colors.red
                        : Theme.of(ctx).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      bloqueado
                          ? 'Permiso de ${recurso.nombre} bloqueado'
                          : 'Sin acceso a ${recurso.nombre}',
                      key: const Key('titulo_alternativa'),
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                bloqueado
                    ? 'Lo rechazaste de forma permanente. Puedes activarlo en Ajustes o continuar con otra opción:'
                    : 'No hay problema, puedes continuar con otra opción:',
              ),
              const SizedBox(height: 8),
              for (final o in opciones)
                Card(
                  child: ListTile(
                    leading: Icon(o.icono),
                    title: Text(o.titulo),
                    subtitle: o.subtitulo == null ? null : Text(o.subtitulo!),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(ctx, o.accion),
                  ),
                ),
              if (bloqueado)
                Card(
                  color: Theme.of(ctx).colorScheme.secondaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.settings),
                    title: const Text('Abrir Ajustes y activar el permiso'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => Navigator.pop(ctx, () => openAppSettings()),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  elegida?.call();
}
