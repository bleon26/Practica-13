# Matriz de Permisos · Reporte de Incidencias UTXJ

**Asignatura:** Desarrollo Móvil Integral · Semana 13 — Gestión y Políticas de Permisos Móviles
**Programa:** IDGS Décimo Cuatrimestre · Grupo B
**Aplicación:** *Reporte UTXJ* (`mx.edu.utxj.permisos_app`), Flutter + `permission_handler` 13.1.1

## 1. Descripción de la aplicación

*Reporte UTXJ* permite levantar **reportes de incidencias** en el campus (equipo dañado, proyector
que no enciende, fugas, etc.). Cada reporte contiene:

| Campo | Vía automática (con permiso) | Vía manual (sin permiso) |
|---|---|---|
| Folio del equipo | Escaneo del **código QR** con la cámara | Teclear el folio |
| Ubicación | Coordenadas **GPS** | Elegir el edificio de una lista |
| Observaciones | **Dictado por voz** | Teclado |
| Evidencias | **Tomar foto** con la cámara | Elegir fotos de la **galería** (Photo Picker, sin permiso) |

Los reportes se guardan en el almacenamiento privado de la app (`reportes.json` y la carpeta
`evidencias/`), en modo **Offline-First**: quedan como *"Pendiente de sincronizar"*.

Cada campo se puede llenar sin conceder ningún permiso. Así la app cumple el **principio de mínimo
privilegio** y la **Guía 5.1.1 de Apple** (no bloquear el flujo por falta de permiso).

## 2. Matriz de permisos

| Permiso (Android) | Permiso iOS (Info.plist) | Tipo | Justificación funcional | Momento de solicitud | Plan ante rechazo |
|---|---|---|---|---|---|
| `CAMERA` | `NSCameraUsageDescription` | **Peligroso** | Escaneo de códigos QR para obtener el folio y captura de fotos de evidencia | Al tocar el ícono **QR** del folio o **"Tomar foto"** | Ingreso manual del folio; adjuntar foto desde la galería |
| `ACCESS_FINE_LOCATION` + `ACCESS_COARSE_LOCATION` | `NSLocationWhenInUseUsageDescription` | **Peligroso** | Geolocalización del reporte | Al tocar **"Usar GPS"** | Selección manual del edificio |
| `RECORD_AUDIO` | `NSMicrophoneUsageDescription` + `NSSpeechRecognitionUsageDescription` | **Peligroso** | Dictado de observaciones | Al tocar el **micrófono** de Observaciones | Entrada por teclado |
| `INTERNET` | — | **Normal** | Sincronización con la API en la nube | Automático al instalar | Modo Offline-First local |
| `ACCESS_NETWORK_STATE` | — | **Normal** | Lo agrega la librería de Google (`datatransport`) que usa el escáner ML Kit de `mobile_scanner` | Automático al instalar | No aplica (solo consulta si hay red) |

### Galería sin permiso: Photo Picker

Para adjuntar fotos existentes se usa el **Photo Picker** del sistema (`image_picker` →
`pickMultiImage`). En Android 13+ e iOS 14+ el usuario elige las fotos y la app **solo recibe esas
fotos**: es el acceso granular más estricto posible y **no requiere permiso**.

### Permisos que deliberadamente **no** se declaran

| Permiso | Motivo |
|---|---|
| `READ_MEDIA_IMAGES` / `READ_EXTERNAL_STORAGE` | El Photo Picker no los necesita. Google Play solo permite `READ_MEDIA_IMAGES` a apps cuyo propósito principal sea gestionar fotos. Declararlo sería un **permiso huérfano**. |
| `ACCESS_BACKGROUND_LOCATION` | La ubicación solo se usa con el formulario abierto. |
| `WRITE_EXTERNAL_STORAGE` | Las evidencias se guardan en el directorio privado de la app. |
| `READ_CONTACTS` | No hay función que lo use. |
| `NSUserTrackingUsageDescription` (ATT) | La app no rastrea al usuario. |

Verificación del APK final con `aapt dump permissions`:

```
uses-permission: name='android.permission.INTERNET'
uses-permission: name='android.permission.CAMERA'
uses-permission: name='android.permission.ACCESS_COARSE_LOCATION'
uses-permission: name='android.permission.ACCESS_FINE_LOCATION'
uses-permission: name='android.permission.RECORD_AUDIO'
uses-permission: name='android.permission.ACCESS_NETWORK_STATE'
```

## 3. Clasificación: normales vs. peligrosos

| Criterio | Normales (INTERNET, ACCESS_NETWORK_STATE) | Peligrosos (CAMERA, LOCATION, RECORD_AUDIO) |
|---|---|---|
| Nivel de riesgo | Bajo impacto en privacidad | Acceso a datos sensibles |
| Otorgamiento | Automático al instalar | Aprobación manual en ejecución |
| Revocación | No revocable por el usuario | Revocable en cualquier momento desde Ajustes |

## 4. Flujo implementado (ciclo de vida del runtime permission)

Implementado en [`lib/services/permission_flow.dart`](../lib/services/permission_flow.dart) y usado por
cada botón del formulario ([`lib/screens/nuevo_reporte_screen.dart`](../lib/screens/nuevo_reporte_screen.dart)):

1. **Verificar estado** — `await permiso.status`. Si ya está concedido, se abre el hardware directamente.
2. **Evaluar rationale** — `shouldShowRequestRationale` detecta si el usuario ya lo rechazó antes (Android).
3. **Diálogo educativo** — `AlertDialog` que explica el beneficio, con **"Ahora no"** y **"Continuar"**. Si hubo un rechazo previo, añade un aviso con la alternativa.
4. **Prompt del sistema** — `await permiso.request()`.
5. **Manejar respuesta**:
   - Concedido → se abre el escáner QR, el GPS, el dictado o la cámara.
   - Rechazo temporal → SnackBar con la alternativa; el cursor pasa al campo manual.
   - Rechazo permanente → SnackBar *"Permiso bloqueado. Habilítalo en Ajustes"* con la acción **Ajustes** (`openAppSettings()`).

### Protección contra crash

- Android lanza `SecurityException` si una app que declara `CAMERA` abre la cámara del sistema
  (`ACTION_IMAGE_CAPTURE`) sin tener el permiso. Por eso **"Tomar foto" siempre pasa primero por el flujo**.
- El GPS está envuelto en `try/catch`. Si el permiso se revoca entre la verificación y el uso, o si el
  GPS está apagado, se avisa al usuario (con la acción **Activar**) y se usa la lista de edificios.

## 5. Caso especial: ubicación en Android 12+

- Se declaran **FINE y COARSE juntas**.
- Si el usuario elige **"Aproximada"**, `Geolocator.getLocationAccuracy()` devuelve `reduced`. El reporte
  guarda las coordenadas con la etiqueta *"Ubicación aproximada"* y su precisión (±m). Ambas se aceptan.

## 6. Configuración iOS

- **Info.plist:** *Purpose Strings* para cámara, ubicación, micrófono, reconocimiento de voz y fotos.
- **Podfile:** solo `PERMISSION_CAMERA`, `PERMISSION_LOCATION_WHENINUSE` y `PERMISSION_MICROPHONE`.
  El resto del código de `permission_handler` no se compila.

## 7. Anti-patrones evitados

| Anti-patrón | Cómo se evita |
|---|---|
| Avalancha al iniciar | La pantalla principal solo lista reportes; no pide nada. |
| Bucle infinito | Solo se pide cuando el usuario toca el botón de la función. |
| Permisos huérfanos | Se eliminaron `READ_MEDIA_IMAGES` y `READ_CONTACTS`; cada permiso restante tiene una función. |
| Crash por revocación | Verificación antes de cada uso, `try/catch` en el hardware y estado recalculado al volver de Ajustes. |
| Bloquear el flujo | Todo reporte se puede completar con las vías manuales. |
