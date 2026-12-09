# Matriz de Permisos · Reporte de Incidencias UTXJ

**Asignatura:** Desarrollo Móvil Integral · Semana 13 — Gestión y Políticas de Permisos Móviles
**Programa:** IDGS Décimo Cuatrimestre · Grupo B
**Aplicación:** *Reporte UTXJ* (`mx.edu.utxj.permisos_app`), Flutter + `permission_handler` 13.1.1

## 1. Descripción de la aplicación

*Reporte UTXJ* permite a alumnos y personal levantar reportes de incidencias en el campus (equipo dañado,
aula sin proyector, fugas, etc.). Cada reporte puede incluir un folio del equipo, la ubicación,
observaciones, una foto de evidencia y el responsable al que se notifica.

Cada dato tiene **una forma automática** (que usa un recurso sensible) y **una forma manual**
(que no requiere permisos). Así la app cumple el **principio de mínimo privilegio** y nunca se
bloquea si el usuario rechaza un permiso.

## 2. Matriz de permisos

| Permiso (Android) | Permiso iOS (Info.plist) | Tipo | Justificación funcional | Momento de solicitud | Plan ante rechazo |
|---|---|---|---|---|---|
| `CAMERA` | `NSCameraUsageDescription` | **Peligroso** | Escaneo de códigos QR del equipo/aula para obtener el folio | Al tocar **"Escanear QR del activo"** | Ingreso manual de folio |
| `ACCESS_FINE_LOCATION` + `ACCESS_COARSE_LOCATION` | `NSLocationWhenInUseUsageDescription` | **Peligroso** | Geolocalización del reporte para que mantenimiento ubique la incidencia | Al tocar **"Geolocalizar el reporte"** | Selección manual del edificio en el mapa/lista |
| `RECORD_AUDIO` | `NSMicrophoneUsageDescription` | **Peligroso** | Dictado de observaciones | Al tocar **"Dictar observaciones"** | Entrada por teclado |
| `READ_MEDIA_IMAGES` (API 33+), `READ_MEDIA_VISUAL_USER_SELECTED` (API 34+), `READ_EXTERNAL_STORAGE` (≤ API 32) | `NSPhotoLibraryUsageDescription` | **Peligroso** | Adjuntar foto de evidencia desde la galería (acceso granular) | Al tocar **"Adjuntar fotos de evidencia"** | Reporte sin foto, con descripción textual |
| `READ_CONTACTS` | `NSContactsUsageDescription` | **Peligroso** | Elegir de la agenda al responsable a notificar | Al tocar **"Notificar a un responsable"** | Captura manual de nombre y correo |
| `INTERNET` | — (no requiere) | **Normal** | Sincronización con la API en la nube | Concedido automáticamente al instalar | Modo Offline-First local |

### Permisos que deliberadamente **no** se declaran

| Permiso | Motivo |
|---|---|
| `ACCESS_BACKGROUND_LOCATION` | La ubicación solo se usa con la app abierta. Pedirla exige aprobación previa en Google Play y no tiene justificación. |
| `WRITE_EXTERNAL_STORAGE` / `MANAGE_EXTERNAL_STORAGE` | La app solo lee imágenes; no escribe en almacenamiento compartido. |
| `NSUserTrackingUsageDescription` (ATT) | La app no rastrea al usuario entre apps. |

## 3. Clasificación: normales vs. peligrosos

| Criterio | Normales (INTERNET) | Peligrosos (CAMERA, LOCATION, RECORD_AUDIO, READ_MEDIA_IMAGES, READ_CONTACTS) |
|---|---|---|
| Nivel de riesgo | Bajo impacto en privacidad | Acceso a datos sensibles |
| Otorgamiento | Automático al instalar | Aprobación manual en ejecución |
| Revocación | No revocable por el usuario | Revocable en cualquier momento desde Ajustes |

## 4. Flujo implementado (ciclo de vida del runtime permission)

Implementado en [`lib/services/permission_flow.dart`](../lib/services/permission_flow.dart):

1. **Verificar estado** — `await permiso.status`. Si ya está concedido, se ejecuta la función directamente.
2. **Evaluar rationale** — `shouldShowRequestRationale` detecta si el usuario ya lo rechazó antes (Android).
3. **Diálogo educativo** — `AlertDialog` de Material 3 que explica el beneficio, con **"Ahora no"** (sin coerción) y **"Continuar"**. Si hubo un rechazo previo, añade un aviso con la alternativa disponible.
4. **Prompt del sistema** — `await permiso.request()`.
5. **Manejar respuesta**:
   - `isGranted` / `isLimited` → se abre la función completa.
   - `isDenied` (rechazo temporal) → SnackBar informativo y **plan alternativo**. Se reintenta solo cuando el usuario vuelve a tocar la acción.
   - `isPermanentlyDenied` / `isRestricted` → SnackBar *"Permiso bloqueado. Habilítalo en Ajustes"* con la acción **Ajustes** (`openAppSettings()`) y **plan alternativo**.

## 5. Caso especial: ubicación en Android 12+

- Se declaran **FINE y COARSE juntas**, como exige Android 12+.
- Se pide `Permission.locationWhenInUse`; el usuario puede elegir **"Aproximada"** (~3 km), que basta para ubicar el edificio. La app acepta ambas precisiones.

## 6. Configuración iOS

- **Info.plist:** *Purpose Strings* para cámara, ubicación, micrófono, fotos y contactos. Sin ellos iOS cierra la app al pedir el permiso.
- **Podfile:** las macros `PERMISSION_CAMERA`, `PERMISSION_LOCATION_WHENINUSE`, `PERMISSION_MICROPHONE`, `PERMISSION_PHOTOS` y `PERMISSION_CONTACTS` compilan **solo** el código de los permisos usados. Así se evitan rechazos en App Store por APIs sensibles sin uso.
- iOS muestra el prompt nativo **una sola vez**; después solo se puede guiar a Ajustes, y el flujo lo hace con `isPermanentlyDenied`.

## 7. Anti-patrones evitados

| Anti-patrón | Cómo se evita |
|---|---|
| Avalancha al iniciar | `HomeScreen` **no pide nada** al abrir; solo consulta y muestra estados. |
| Bucle infinito de solicitud | Nunca se vuelve a pedir automáticamente; solo cuando el usuario toca la acción. |
| Permisos huérfanos | Cada permiso del Manifest tiene una función en la app (verificado con `aapt dump permissions`). |
| Crash por revocación | El estado se vuelve a consultar en cada uso y al volver a la app (`didChangeAppLifecycleState.resumed`). Sin permiso, se usa el modo alternativo. |
| Bloquear el flujo (Guía 5.1.1 de Apple) | Cada función tiene un modo alternativo y el reporte se puede completar sin conceder ningún permiso. |

## 8. Cumplimiento en tiendas

- **Google Play — Data Safety:** se declara la recolección de ubicación aproximada/precisa (opcional, para la función de la app), fotos (opcional) y contactos (no se transmiten; solo se leen en el dispositivo). No hay ubicación en segundo plano.
- **Apple App Store:** *Purpose Strings* específicos, sin bloqueo del flujo (5.1.1) y sin rastreo (ATT no aplica).
