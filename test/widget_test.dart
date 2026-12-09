import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permisos_app/models/recurso_sensible.dart';
import 'package:permisos_app/models/reporte.dart';
import 'package:permisos_app/services/permission_flow.dart';
import 'package:permisos_app/widgets/dialogo_informativo.dart';
import 'package:permisos_app/widgets/opcion_alternativa.dart';

Widget _host(void Function(BuildContext) onTap) => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(onPressed: () => onTap(context), child: const Text('abrir')),
        ),
      ),
    );

void main() {
  testWidgets('El diálogo informativo ofrece "Ahora no" y devuelve false', (tester) async {
    bool? respuesta;
    await tester.pumpWidget(_host((c) async {
      respuesta = await mostrarDialogoInformativo(c, Recursos.camara);
    }));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Acceso a Cámara Requerido'), findsOneWidget);
    expect(find.text('Ahora no'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.byKey(const Key('aviso_rechazo_previo')), findsNothing);

    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(respuesta, isFalse);
  });

  testWidgets('Con rechazo previo muestra el aviso y "Continuar" devuelve true', (tester) async {
    bool? respuesta;
    await tester.pumpWidget(_host((c) async {
      respuesta = await mostrarDialogoInformativo(c, Recursos.microfono, rechazoPrevio: true);
    }));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('aviso_rechazo_previo')), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(respuesta, isTrue);
  });

  test('Matriz: cada permiso peligroso tiene justificación y plan alternativo', () {
    for (final r in Recursos.peligrosos) {
      expect(r.tipo, TipoPermiso.peligroso);
      expect(r.permiso, isNotNull);
      expect(r.justificacion, isNotEmpty);
      expect(r.planAlternativo, isNotEmpty);
      expect(r.mensajeDialogo, isNotEmpty);
    }
    expect(Recursos.internet.tipo, TipoPermiso.normal);
  });

  test('Reporte se serializa y deserializa sin perder datos', () {
    final original = Reporte(
      id: '1',
      fecha: DateTime(2026, 12, 8, 17, 30),
      folio: 'UTXJ-LAB-0421',
      origenFolio: 'QR',
      categoria: 'Equipo de cómputo',
      observaciones: 'El proyector no enciende',
      latitud: 20.2786,
      longitud: -97.9585,
      precisionMetros: 12,
      ubicacionAproximada: true,
      edificio: 'Docencia I',
      evidencias: const ['/data/evidencias/1_0.jpg'],
    );
    final copia = Reporte.fromJson(jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>);
    expect(copia.folio, original.folio);
    expect(copia.origenFolio, 'QR');
    expect(copia.latitud, original.latitud);
    expect(copia.ubicacionAproximada, isTrue);
    expect(copia.evidencias, original.evidencias);
    expect(copia.sincronizado, isFalse); // Offline-First
    expect(copia.tieneGps, isTrue);
    expect(formatearFecha(copia.fecha), '08/12/2026 17:30');
  });

  testWidgets('Si el permiso se niega se muestra la opción alternativa', (tester) async {
    var manual = false;
    await tester.pumpWidget(_host((c) => mostrarOpcionesAlternativas(
          c,
          recurso: Recursos.multimedia,
          resultado: ResultadoPermiso.bloqueado,
          opciones: [
            OpcionAlternativa(
              icono: Icons.edit_note,
              titulo: 'Describir la evidencia por texto',
              accion: () => manual = true,
            ),
          ],
        )));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Permiso de Fotos (Galería) bloqueado'), findsOneWidget);
    expect(find.text('Abrir Ajustes y activar el permiso'), findsOneWidget);
    await tester.tap(find.text('Describir la evidencia por texto'));
    await tester.pumpAndSettle();
    expect(manual, isTrue);
  });
}
