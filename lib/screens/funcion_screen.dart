import 'package:material_ui/material_ui.dart';

import '../models/recurso_sensible.dart';
import '../services/permission_flow.dart';

/// Pantalla de cada función del reporte.
///
/// - Con permiso (concedido/limitado): modo completo con el hardware.
/// - Sin permiso (denegado/bloqueado): plan alternativo. La app NUNCA se
///   bloquea por falta de permiso (Guía 5.1.1 de Apple / degradación elegante).
///
/// Nota: el acceso real al hardware (cámara, GPS, grabación) se simula para
/// centrar la práctica en el flujo de permisos sin añadir más plugins.
class FuncionScreen extends StatelessWidget {
  const FuncionScreen({super.key, required this.recurso, required this.resultado});

  final RecursoSensible recurso;
  final ResultadoPermiso resultado;

  bool get _conPermiso =>
      resultado == ResultadoPermiso.concedido || resultado == ResultadoPermiso.limitado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(recurso.funcion)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: _conPermiso ? scheme.primaryContainer : scheme.errorContainer,
            child: ListTile(
              leading: Icon(_conPermiso ? Icons.verified_user : Icons.alt_route),
              title: Text(_conPermiso
                  ? (resultado == ResultadoPermiso.limitado
                      ? 'Acceso limitado concedido'
                      : 'Permiso concedido')
                  : 'Modo alternativo'),
              subtitle: Text(_conPermiso
                  ? 'Función completa con ${recurso.nombre.toLowerCase()}.'
                  : 'Sin acceso a ${recurso.nombre.toLowerCase()}: ${recurso.planAlternativo}'),
            ),
          ),
          const SizedBox(height: 16),
          if (_conPermiso) _ModoCompleto(recurso: recurso) else _ModoAlternativo(recurso: recurso),
          if (resultado == ResultadoPermiso.bloqueado) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => PermissionFlow.gestionarRechazoPermiso(context, recurso),
              icon: const Icon(Icons.settings),
              label: const Text('¿Quieres activarlo? Abrir Ajustes'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModoCompleto extends StatelessWidget {
  const _ModoCompleto({required this.recurso});
  final RecursoSensible recurso;

  @override
  Widget build(BuildContext context) {
    final (String titulo, String detalle) = switch (recurso.id) {
      'camara' => ('Escáner QR activo', 'Apunta al código QR del equipo. Folio detectado: UTXJ-LAB-0421'),
      'ubicacion' => ('Ubicación obtenida', 'Lat 20.2786, Lng -97.9585 · Edificio Docencia I'),
      'microfono' => ('Dictado en curso…', '"El proyector del aula 3 no enciende."'),
      'multimedia' => ('Galería disponible', 'Selecciona una foto de evidencia para adjuntar.'),
      'contactos' => ('Agenda disponible', 'Selecciona al responsable del área.'),
      _ => ('Función disponible', ''),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(recurso.icono, size: 96, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(titulo, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(detalle, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _ModoAlternativo extends StatefulWidget {
  const _ModoAlternativo({required this.recurso});
  final RecursoSensible recurso;

  @override
  State<_ModoAlternativo> createState() => _ModoAlternativoState();
}

class _ModoAlternativoState extends State<_ModoAlternativo> {
  final _texto = TextEditingController();
  final _texto2 = TextEditingController();
  String? _edificio;

  static const _edificios = [
    'Docencia I',
    'Docencia II',
    'Laboratorio de Cómputo',
    'Biblioteca',
    'Rectoría',
  ];

  @override
  void dispose() {
    _texto.dispose();
    _texto2.dispose();
    super.dispose();
  }

  void _guardar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dato capturado manualmente. El reporte continúa.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final campos = switch (widget.recurso.id) {
      'camara' => [
          TextField(
            controller: _texto,
            decoration: const InputDecoration(
              labelText: 'Folio del equipo',
              hintText: 'UTXJ-LAB-0000',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.keyboard),
            ),
          ),
        ],
      'ubicacion' => [
          const Text('Selecciona el edificio en el mapa del campus:'),
          const SizedBox(height: 8),
          RadioGroup<String>(
            groupValue: _edificio,
            onChanged: (v) => setState(() => _edificio = v),
            child: Column(
              children: [
                for (final e in _edificios)
                  RadioListTile<String>(
                    value: e,
                    title: Text(e),
                    secondary: const Icon(Icons.apartment),
                  ),
              ],
            ),
          ),
        ],
      'microfono' => [
          TextField(
            controller: _texto,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Observaciones (teclado)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      'multimedia' => [
          TextField(
            controller: _texto,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Describe la evidencia (sin foto)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      'contactos' => [
          TextField(
            controller: _texto,
            decoration: const InputDecoration(
              labelText: 'Nombre del responsable',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _texto2,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Correo del responsable',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      _ => <Widget>[],
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...campos,
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _guardar,
          icon: const Icon(Icons.check),
          label: const Text('Guardar en el reporte'),
        ),
      ],
    );
  }
}
