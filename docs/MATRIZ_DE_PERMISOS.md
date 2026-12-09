# Matriz de Permisos · Reporte de Incidencias UTXJ

**Asignatura:** Desarrollo Móvil Integral · Semana 13 — Gestión y Políticas de Permisos Móviles
**Programa:** IDGS Décimo Cuatrimestre · Grupo B
**Aplicación:** *Reporte UTXJ* (`mx.edu.utxj.permisos_app`), Flutter + `permission_handler` 13.1.1

## 1. Descripción de la aplicación

*Reporte UTXJ* permite levantar **reportes de incidencias** en el campus (equipo dañado, proyector
que no enciende, fugas, etc.). Cada campo del reporte tiene una vía que **pide permiso** y, si el usuario
no lo concede, la app **muestra otra opción** para completar el dato:

| Campo | Vía con permiso | Opción que se muestra si no se concede |
|---|---|---|
| Folio del equipo | Escaneo del **código QR** (cámara) | Escribir el folio manualmente |
| Ubicación | Coordenadas **GPS** | Seleccionar el edificio en la lista del campus |
| Observaciones | **Dictado por voz** (micrófono) | Escribir con el teclado |
| Evidencias | **Tomar foto** (cámara) | Adjuntar de la galería o describir la evidencia por texto |
| Evidencias | Adjuntar de la **galería** (fotos) | Tomar la foto con la cámara o describir la evidencia por texto |
| Responsable | Elegir de los **contactos** | Escribir nombre y teléfono/correo |

Los reportes se guardan en el almacenamiento privado de la app (`reportes.json` y la carpeta
`evidencias/`), en modo **Offline-First**: quedan como *"Pendiente de sincronizar"*.

## 2. Matriz de permisos

| Permiso (Android) | Permiso iOS (Info.plist) | Tipo | Justificación funcional | Momento de solicitud | Plan ante rechazo |
|---|---|---|---|---|---|
| `CAMERA` | `NSCameraUsageDescription` | **Peligroso** | Escaneo de códigos QR (folio) y captura de fotos de evidencia | Al tocar el ícono **QR** o **"Tomar foto"** | Ingreso manual de folio; galería o descripción por texto |
| `ACCESS_FINE_LOCATION` + `ACCESS_COARSE_LOCATION` | `NSLocationWhenInUseUsageDescription` | **Peligroso** | Geolocalización del reporte | Al tocar **"Usar GPS"** | Selección manual del edificio |
| `RECORD_AUDIO` | `NSMicrophoneUsageDescription` + `NSSpeechRecognitionUsageDescription` | **Peligroso** | Dictado de observaciones | Al tocar el **micrófono** | Entrada por teclado |
| `READ_MEDIA_IMAGES` (API 33+), `READ_MEDIA_VISUAL_USER_SELECTED` (API 34+), `READ_EXTERNAL_STORAGE` (≤ API 32) | `NSPhotoLibraryUsageDescription` | **Peligroso** | Adjuntar fotos de evidencia desde la galería (acceso granular) | Al tocar **"Galería"** | Tomar foto con la cámara o describir la evidencia |
| `READ_CONTACTS` | `NSContactsUsageDescription` | **Peligroso** | Elegir de la agenda al responsable a notificar | Al tocar **"Contactos"** | Captura manual de nombre y teléfono/correo |
| `INTERNET` | — | **Normal** | Sincronización con la API en la nube | Automático al instalar | Modo Offline-First local |
| `ACCESS_NETWORK_STATE` | — | **Normal** | Lo agrega la librería de Google (`datatransport`) que usa el escáner ML Kit de `mobile_scanner` | Automático al instalar | No aplica |

### Permisos que deliberadamente **no** se declaran

| Permiso | Motivo |
|---|---|
| `ACCESS_BACKGROUND_LOCATION` | La ubicación solo se usa con el formulario abierto. Pedirla exige aprobación previa en Google Play. |
| `WRITE_EXTERNAL_STORAGE` / `MANAGE_EXTERNAL_STORAGE` | Las evidencias se guardan en el directorio privado de la app. |
| `WRITE_CONTACTS` | La agenda solo se lee. |
| `NSUserTrackingUsageDescription` (ATT) | La app no rastrea al usuario. |

Verificación del APK final con `aapt dump permissions`:

```
uses-permission: name='android.permission.INTERNET'
uses-permission: name='android.permission.CAMERA'
uses-permission: name='android.permission.ACCESS_COARSE_LOCATION'
uses-permission: name='android.permission.ACCESS_FINE_LOCATION'
uses-permission: name='android.permission.RECORD_AUDIO'
uses-permission: name='android.permission.READ_MEDIA_IMAGES'
uses-permission: name='android.permission.READ_MEDIA_VISUAL_USER_SELECTED'
uses-permission: name='android.permission.READ_EXTERNAL_STORAGE' maxSdkVersion='32'
uses-permission: name='android.permission.READ_CONTACTS'
uses-permission: name='android.permission.ACCESS_NETWORK_STATE'
```

## 3. Clasificación: normales vs. peligrosos

| Criterio | Normales (INTERNET, ACCESS_NETWORK_STATE) | Peligrosos (CAMERA, LOCATION, RECORD_AUDIO, READ_MEDIA_IMAGES, READ_CONTACTS) |
|---|---|---|
| Nivel de riesgo | Bajo impacto en privacidad | Acceso a datos sensibles |
| Otorgamiento | Automático al instalar | Aprobación manual en ejecución |
| Revocación | No revocable por el usuario | Revocable en cualquier momento desde Ajustes |

## 4. Flujo implementado (ciclo de vida del runtime permission)

[`lib/services/permission_flow.dart`](../lib/services/permission_flow.dart) lo implementa y cada botón del formulario
([`lib/screens/nuevo_reporte_screen.dart`](../lib/screens/nuevo_reporte_screen.dart)) lo usa:

1. **Verificar estado** — `await permiso.status`. Si ya está concedido, se usa el recurso directamente.
2. **Evaluar rationale** — `shouldShowRequestRationale` detecta si el usuario ya lo rechazó antes (Android).
3. **Diálogo educativo** — `AlertDialog` que explica el beneficio, con **"Ahora no"** y **"Continuar"**. Si hubo un rechazo previo, añade un aviso.
4. **Prompt del sistema** — `await permiso.request()`.
5. **Manejar respuesta**:
   - **Concedido o limitado** → se abre el escáner QR, el GPS, el dictado, la cámara, la galería o la agenda.
   - **"Ahora no" o rechazo temporal** → se muestra el panel **"Sin acceso a …"** con la opción alternativa ([`lib/widgets/opcion_alternativa.dart`](../lib/widgets/opcion_alternativa.dart)).
   - **Rechazo permanente** → panel **"Permiso de … bloqueado"** con la opción alternativa **y** el botón **"Abrir Ajustes y activar el permiso"** (`openAppSettings()`).

### Protección contra crash

- Android lanza `SecurityException` si una app que declara `CAMERA` abre la cámara del sistema sin tener
  el permiso. Por eso **"Tomar foto" siempre pasa primero por el flujo**.
- El GPS, la galería y la agenda están envueltos en `try/catch`. Si el permiso se revoca o el GPS está
  apagado, se avisa al usuario y se ofrece la vía manual.

## 5. Casos especiales

- **Ubicación en Android 12+:** se declaran FINE y COARSE juntas. Si el usuario elige **"Aproximada"**,
  `Geolocator.getLocationAccuracy()` devuelve `reduced` y el reporte guarda *"Ubicación aproximada"* con su precisión (±m).
- **Fotos en Android 14+:** si el usuario elige **"Seleccionar fotos"**, el estado es `limited` y se acepta.
- **Fotos en Android ≤ 12:** un `MethodChannel` consulta el API level y se pide `READ_EXTERNAL_STORAGE` en lugar de `READ_MEDIA_IMAGES`.

## 6. Configuración iOS

- **Info.plist:** *Purpose Strings* para cámara, ubicación, micrófono, reconocimiento de voz, fotos y contactos.
- **Podfile:** `PERMISSION_CAMERA`, `PERMISSION_LOCATION_WHENINUSE`, `PERMISSION_MICROPHONE`, `PERMISSION_PHOTOS`
  y `PERMISSION_CONTACTS`. El resto del código de `permission_handler` no se compila.

## 7. Anti-patrones evitados

| Anti-patrón | Cómo se evita |
|---|---|
| Avalancha al iniciar | La pantalla principal solo lista reportes; no pide nada. |
| Bucle infinito | Solo se pide cuando el usuario toca el botón de la función. |
| Permisos huérfanos | Cada permiso del Manifest tiene un botón que lo usa. |
| Crash por revocación | Verificación antes de cada uso, `try/catch` y estado recalculado al volver de Ajustes. |
| Bloquear el flujo | Cada negativa muestra una opción alternativa y el reporte siempre se puede guardar. |
