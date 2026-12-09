import 'package:material_ui/material_ui.dart';

import '../models/recurso_sensible.dart';

/// PASO 3 · Diálogo educativo (pre-permiso).
///
/// Se muestra ANTES del prompt nativo para explicar el beneficio. Incluye un
/// botón claro de cancelación ("Ahora no") para no coaccionar al usuario y
/// evitar que el SO marque el permiso como rechazado definitivamente.
///
/// Devuelve `true` si el usuario quiere continuar con la solicitud nativa.
Future<bool> mostrarDialogoInformativo(
  BuildContext context,
  RecursoSensible recurso, {
  bool rechazoPrevio = false,
}) async {
  final resultado = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      icon: Icon(recurso.icono, size: 36),
      title: Text(recurso.tituloDialogo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(recurso.mensajeDialogo),
          if (rechazoPrevio) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Antes rechazaste este permiso. Si vuelves a rechazarlo podrás '
                'seguir usando la opción alternativa: ${recurso.planAlternativo.toLowerCase()}',
                key: const Key('aviso_rechazo_previo'),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
  return resultado ?? false;
}
