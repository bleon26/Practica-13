# Reporte UTXJ · Práctica Semana 13: Gestión de Permisos Móviles

App Flutter para **levantar reportes de incidencias** en el campus usando **Runtime Permissions**
con `permission_handler`: diálogos informativos, manejo de rechazos (temporal y permanente),
`openAppSettings()` y degradación elegante. Hecha para *Desarrollo Móvil Integral* (IDGS,
10.º cuatrimestre, Grupo B, UTXJ).

## Funciones

| Campo del reporte | Pide permiso | Si no se concede, muestra otra opción |
|---|---|---|
| Folio | Escaneo de **QR** (`mobile_scanner`, CAMERA) | Teclear folio |
| Ubicación | **GPS** (`geolocator`, FINE + COARSE) | Lista de edificios |
| Observaciones | **Dictado** (`speech_to_text`, RECORD_AUDIO) | Teclado |
| Evidencias | **Tomar foto** (`image_picker`, CAMERA) | Galería o descripción por texto |
| Evidencias | **Galería** (`image_picker`, READ_MEDIA_IMAGES) | Tomar foto o descripción por texto |
| Responsable | **Contactos** (`flutter_contacts`, READ_CONTACTS) | Nombre y teléfono/correo manual |

Los reportes y sus fotos se guardan en el almacenamiento privado de la app (`path_provider`), en modo
Offline-First (*pendiente de sincronizar*).

## Entregables

| # | Entregable | Ubicación |
|---|---|---|
| 1 | Matriz de permisos | [docs/MATRIZ_DE_PERMISOS.md](docs/MATRIZ_DE_PERMISOS.md) |
| 2 | Código fuente | Este repositorio Git |
| 3 | Evidencia de pruebas | [docs/EVIDENCIAS.md](docs/EVIDENCIAS.md) + `docs/evidencias/*.png` |

## Estructura

```
lib/
├── main.dart
├── models/
│   ├── recurso_sensible.dart        # Matriz en código: permiso, justificación, plan alternativo
│   └── reporte.dart                 # Modelo del reporte (JSON)
├── services/
│   ├── permission_flow.dart         # Ciclo de vida: estado → rationale → diálogo → request → respuesta
│   └── reporte_repository.dart      # Guardado local de reportes y evidencias
├── widgets/dialogo_informativo.dart # showDialog educativo ("Ahora no" / "Continuar")
├── widgets/opcion_alternativa.dart  # Panel "otra opción" cuando se niega un permiso
└── screens/
    ├── home_screen.dart             # Lista de reportes (no pide permisos al iniciar)
    ├── nuevo_reporte_screen.dart    # Formulario: QR, GPS, dictado, evidencias
    ├── qr_scanner_screen.dart       # Escáner QR con la cámara
    ├── detalle_reporte_screen.dart  # Detalle y eliminación
    └── permisos_screen.dart         # Estado de cada permiso + Ajustes
android/app/src/main/AndroidManifest.xml  # Permisos declarados
ios/Runner/Info.plist                     # Purpose Strings
ios/Podfile                               # Macros PERMISSION_* de permission_handler
test/widget_test.dart                     # Pruebas del diálogo, la matriz y el modelo
```

## Ejecutar

```bash
flutter pub get
flutter test
flutter run                 # con un teléfono conectado
flutter build apk --release # build/app/outputs/flutter-apk/app-release.apk
```

Requisitos: Flutter 3.50 / Dart 3.14. `compileSdk = 37` (lo exige `permission_handler_android` 14.x).
El dictado necesita el servicio de reconocimiento de voz de Google en el teléfono.
