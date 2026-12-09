# Reporte UTXJ · Práctica Semana 13: Gestión de Permisos Móviles

App Flutter que implementa **Runtime Permissions** con `permission_handler`: diálogos
informativos, manejo de rechazos (temporal y permanente), `openAppSettings()` y degradación
elegante. Hecha para *Desarrollo Móvil Integral* (IDGS, 10.º cuatrimestre, Grupo B, UTXJ).

## Entregables

| # | Entregable | Ubicación |
|---|---|---|
| 1 | Matriz de permisos | [docs/MATRIZ_DE_PERMISOS.md](docs/MATRIZ_DE_PERMISOS.md) |
| 2 | Código fuente | Este repositorio Git |
| 3 | Evidencia de pruebas | [docs/EVIDENCIAS.md](docs/EVIDENCIAS.md) + `docs/evidencias/*.png` |

## Estructura

```
lib/
├── main.dart                        # MaterialApp (Material 3)
├── models/recurso_sensible.dart     # Matriz en código: permiso, justificación, plan alternativo
├── services/permission_flow.dart    # Ciclo de vida: estado → rationale → diálogo → request → respuesta
├── widgets/dialogo_informativo.dart # showDialog educativo ("Ahora no" / "Continuar")
└── screens/
    ├── home_screen.dart             # Estado de cada permiso; nada se pide al iniciar
    └── funcion_screen.dart          # Modo completo vs. modo alternativo
android/app/src/main/AndroidManifest.xml   # Permisos declarados
android/app/src/main/kotlin/.../MainActivity.kt  # Canal para el API level (fotos vs. storage)
ios/Runner/Info.plist                # Purpose Strings
ios/Podfile                          # Macros PERMISSION_* de permission_handler
test/widget_test.dart                # Pruebas del diálogo y la matriz
```

## Ejecutar

```bash
flutter pub get
flutter test
flutter run                 # con un teléfono o emulador conectado
flutter build apk --release # build/app/outputs/flutter-apk/app-release.apk
```

Requisitos: Flutter 3.50 / Dart 3.14. `compileSdk = 37` (lo exige `permission_handler_android` 14.x).

> El acceso real al hardware (escáner QR, GPS, grabación) está **simulado** a propósito: la práctica
> trata del flujo de permisos y no se añadieron plugins de cámara ni de ubicación.
