import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permisos_app/models/recurso_sensible.dart';
import 'package:permisos_app/widgets/dialogo_informativo.dart';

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
}
