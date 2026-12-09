# Reporte UTXJ · Gestión de Permisos Móviles

**Práctica Semana 13 · Desarrollo Móvil Integral**
Universidad Tecnológica de Xicotepec de Juárez · IDGS Décimo Cuatrimestre · Grupo B
Alumno: Brandon Leon Cabrera

App Flutter para **levantar reportes de incidencias** en el campus que pide cada permiso **en tiempo de ejecución**
(`permission_handler`). Primero explica para qué lo necesita y, si el usuario no lo concede, **muestra otra opción** para que el
reporte se pueda terminar de todas formas.

📄 **Documentación completa (PDF):** [docs/Documentacion_Practica13.pdf](docs/Documentacion_Practica13.pdf)

<p align="center">
  <img src="docs/evidencias/02_formulario.jpg" width="200">
  <img src="docs/evidencias/03_dialogo_camara.jpg" width="200">
  <img src="docs/evidencias/10_alternativa_galeria.jpg" width="200">
  <img src="docs/evidencias/13_reporte_guardado.jpg" width="200">
</p>

---

## ¿Qué hace la app?

El usuario llena un reporte con estos datos. Cada uno tiene una vía que **pide permiso** y una **opción alternativa**:

| Campo | Vía con permiso | Permiso | Si no se concede, muestra |
|---|---|---|---|
| Folio del equipo | Escanear el **código QR** | `CAMERA` | Escribir el folio manualmente |
| Ubicación | Coordenadas **GPS** (precisa o aproximada) | `ACCESS_FINE_LOCATION` + `COARSE` | Seleccionar el edificio en una lista |
| Observaciones | **Dictado por voz** | `RECORD_AUDIO` | Escribir con el teclado |
| Evidencias | **Tomar foto** | `CAMERA` | Elegir de la galería o describir la evidencia |
| Evidencias | Elegir de la **galería** | `READ_MEDIA_IMAGES` (≤ API 32: `READ_EXTERNAL_STORAGE`) | Tomar foto o describir la evidencia |
| Responsable | Elegirlo de los **contactos** | `READ_CONTACTS` | Escribir nombre y teléfono/correo |

Los reportes y sus fotos se guardan en el almacenamiento privado del teléfono (**Offline-First**) y quedan como
*"Pendiente de sincronizar"*. Se pueden consultar y eliminar desde la pantalla principal.

## Flujo de permisos (5 pasos)

Todos los botones usan el mismo servicio, [`PermissionFlow.solicitar()`](lib/services/permission_flow.dart):

```
1. Verificar estado  →  2. Evaluar rationale  →  3. Diálogo educativo  →  4. Prompt del sistema  →  5. Manejar respuesta
   permiso.status        ¿lo rechazó antes?       "Ahora no" / "Continuar"   permiso.request()        usar el recurso u otra opción
```

| Resultado | Qué hace la app |
|---|---|
| Concedido o limitado | Abre el escáner QR, el GPS, el dictado, la cámara, la galería o la agenda |
| "Ahora no" o rechazo | Panel **"Sin acceso a …"** con la opción alternativa ([`opcion_alternativa.dart`](lib/widgets/opcion_alternativa.dart)) |
| Rechazo permanente | Panel **"Permiso de … bloqueado"** con la opción alternativa y **"Abrir Ajustes"** (`openAppSettings()`) |

<p align="center"><img src="docs/capturas_codigo/05_permission_flow.png" width="620"></p>

## Buenas prácticas aplicadas

- **Sin avalancha al iniciar:** al abrir la app no se pide ningún permiso; cada uno se pide al tocar su función.
- **Sin bucle infinito:** tras una negativa no se vuelve a insistir sola; se ofrece otra opción.
- **Sin permisos huérfanos:** cada permiso del `AndroidManifest.xml` tiene un botón que lo usa (verificado con `aapt dump permissions`).
- **Sin crash por revocación:** el estado se verifica antes de cada uso y el acceso al hardware va dentro de `try/catch`.
- **Android 12+:** FINE y COARSE se declaran juntas; si el usuario elige "Aproximada", el reporte lo indica con su precisión.
- **Android 14+:** se acepta el acceso parcial a fotos ("Seleccionar fotos").
- **iOS:** *Purpose Strings* en `Info.plist` y macros `PERMISSION_*` en el `Podfile` solo para los permisos usados.

## Capturas en dispositivo (moto g54 5G · Android 15)

| Inicio | Diálogo de cámara | Sin cámara → folio manual | Diálogo de ubicación | Sin GPS → edificio |
|---|---|---|---|---|
| <img src="docs/evidencias/01_inicio.jpg" width="150"> | <img src="docs/evidencias/03_dialogo_camara.jpg" width="150"> | <img src="docs/evidencias/04_alternativa_qr.jpg" width="150"> | <img src="docs/evidencias/05_dialogo_ubicacion.jpg" width="150"> | <img src="docs/evidencias/06_alternativa_gps.jpg" width="150"> |

| Diálogo de micrófono | Sin micrófono → teclado | Diálogo de fotos | Sin galería → otra opción | Diálogo de contactos |
|---|---|---|---|---|
| <img src="docs/evidencias/07_dialogo_microfono.jpg" width="150"> | <img src="docs/evidencias/08_alternativa_microfono.jpg" width="150"> | <img src="docs/evidencias/09_dialogo_fotos.jpg" width="150"> | <img src="docs/evidencias/10_alternativa_galeria.jpg" width="150"> | <img src="docs/evidencias/11_dialogo_contactos.jpg" width="150"> |

| Sin contactos → manual | Reporte guardado |
|---|---|
| <img src="docs/evidencias/12_alternativa_contactos.jpg" width="150"> | <img src="docs/evidencias/13_reporte_guardado.jpg" width="150"> |

## Estructura del proyecto

```
lib/
├── main.dart
├── models/
│   ├── recurso_sensible.dart        # Matriz en código: permiso, justificación, plan alternativo
│   └── reporte.dart                 # Modelo del reporte (JSON)
├── services/
│   ├── permission_flow.dart         # Ciclo de vida del permiso (5 pasos)
│   └── reporte_repository.dart      # Guardado local de reportes y evidencias
├── widgets/
│   ├── dialogo_informativo.dart     # Paso 3: diálogo educativo
│   └── opcion_alternativa.dart      # Paso 5: panel "otra opción"
└── screens/
    ├── home_screen.dart             # Lista de reportes
    ├── nuevo_reporte_screen.dart    # Formulario: QR, GPS, dictado, evidencias, contactos
    ├── qr_scanner_screen.dart       # Escáner QR
    ├── detalle_reporte_screen.dart  # Detalle y eliminación
    └── permisos_screen.dart         # Estado de cada permiso + Ajustes
android/app/src/main/AndroidManifest.xml   # Permisos declarados
ios/Runner/Info.plist                      # Purpose Strings
ios/Podfile                                # Macros PERMISSION_*
test/widget_test.dart                      # Pruebas automatizadas
docs/                                      # PDF, matriz, evidencias y capturas de código
```

## Tecnologías

| Paquete | Uso |
|---|---|
| `permission_handler` 13.1.1 | Estado, rationale, solicitud de permisos y `openAppSettings()` |
| `mobile_scanner` 7.5.0 | Escáner QR |
| `geolocator` 14.2.0 | GPS y detección de ubicación aproximada |
| `speech_to_text` 7.5.0 | Dictado de observaciones |
| `image_picker` 1.2.4 | Cámara y galería |
| `flutter_contacts` 2.6.4 | Lectura de la agenda |
| `path_provider` 2.1.6 | Almacenamiento privado (Offline-First) |

## Ejecutar

Requisitos: Flutter 3.50 / Dart 3.14 y un teléfono Android con depuración USB.

```bash
flutter pub get
flutter test                  # 5 pruebas automatizadas
flutter run                   # instala y abre la app en el teléfono
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

> `android/app/build.gradle.kts` usa `compileSdk = 37` porque lo exige `permission_handler_android` 14.x.
> El dictado necesita el servicio de reconocimiento de voz de Google en el teléfono.

Para repetir las pruebas con todos los permisos sin conceder:

```bash
adb shell pm clear mx.edu.utxj.permisos_app
```

## Documentación

| Documento | Contenido |
|---|---|
| [docs/Documentacion_Practica13.pdf](docs/Documentacion_Practica13.pdf) | Documento completo: objetivo, matriz, arquitectura, código, pruebas y capturas |
| [docs/MATRIZ_DE_PERMISOS.md](docs/MATRIZ_DE_PERMISOS.md) | Matriz de permisos con justificación y plan ante rechazo |
| [docs/EVIDENCIAS.md](docs/EVIDENCIAS.md) | Pruebas automatizadas y en dispositivo |
| [docs/capturas_codigo/](docs/capturas_codigo/) | Capturas de los bloques de código principales |
