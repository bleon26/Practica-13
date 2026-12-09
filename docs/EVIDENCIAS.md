# Evidencia de Pruebas · Runtime Permissions

Dispositivo de prueba: **Motorola moto g54 5G · Android 15 (API 35)**
Fecha: 08 / 12 / 2026

Las capturas se guardan en `docs/evidencias/`. Para capturar desde la PC con el teléfono conectado:

```bash
adb exec-out screencap -p > docs/evidencias/NN_nombre.png
```

Para repetir las pruebas desde cero (sin permisos y sin reportes):

```bash
adb shell pm clear mx.edu.utxj.permisos_app
```

## A. Pruebas automatizadas

```
flutter analyze   → No issues found!
flutter test      → 00:00 +4: All tests passed!
```

| Prueba | Resultado |
|---|---|
| El diálogo informativo ofrece "Ahora no" y devuelve `false` | ✅ |
| Con rechazo previo muestra el aviso y "Continuar" devuelve `true` | ✅ |
| Cada permiso peligroso tiene justificación y plan alternativo | ✅ |
| El reporte se serializa y deserializa sin perder datos | ✅ |
| `aapt dump permissions` del APK: solo los permisos de la matriz | ✅ |

## B. Pruebas manuales en el dispositivo

| # | Escenario | Pasos | Resultado esperado | Captura |
|---|---|---|---|---|
| 01 | Inicio sin avalancha | Abrir la app recién instalada | Lista vacía *"Aún no hay reportes"*; ningún prompt | `01_inicio.png` |
| 02 | Formulario | **Nuevo reporte** | Formulario con Folio (QR), Ubicación (GPS), Observaciones (micrófono) y Evidencias | `02_formulario.png` |
| 03 | Diálogo educativo (cámara) | Tocar el ícono **QR** del folio | Diálogo *"Acceso a Cámara Requerido"* con **Ahora no / Continuar** | `03_dialogo_camara.png` |
| 04 | Prompt nativo | **Continuar** | Diálogo del sistema Android para la cámara | `04_prompt_camara.png` |
| 05 | **Aprobado: escaneo QR** | **Mientras se usa la app** → apuntar a un QR | Se abre el escáner y el folio se llena con el contenido del QR (*"Leído desde código QR"*) | `05_qr_escaneando.png`, `05b_folio_qr.png` |
| 06 | **Rechazado: GPS** | **Usar GPS** → Continuar → **No permitir** | SnackBar *"Permiso de Ubicación denegado. Alternativa: …"*; se usa la lista de edificios | `06_gps_rechazado.png` |
| 07 | Rationale | **Usar GPS** otra vez | El diálogo muestra *"Antes rechazaste este permiso…"* | `07_rationale.png` |
| 08 | Ubicación aproximada | Continuar → elegir **Aproximada** → Mientras se usa la app | Coordenadas con *"±… m · Ubicación aproximada"* | `08_gps_aproximada.png` |
| 09 | Dictado | Tocar el **micrófono** → Continuar → Permitir → hablar | El texto dictado aparece en Observaciones | `09_dictado.png` |
| 10 | Foto de evidencia | **Tomar foto** (la cámara ya está concedida) | Se abre la cámara; la miniatura aparece en Evidencias | `10_foto_evidencia.png` |
| 11 | Galería sin permiso | **Galería** | Se abre el Photo Picker del sistema **sin pedir permiso** | `11_photo_picker.png` |
| 12 | Guardar reporte | **Guardar reporte** | SnackBar *"Reporte … guardado. Pendiente de sincronizar."* y el reporte aparece en la lista | `12_reporte_guardado.png` |
| 13 | Detalle | Tocar el reporte | Folio (QR), categoría, coordenadas, edificio, observaciones y fotos | `13_detalle.png` |
| 14 | **Rechazo permanente** | Nuevo reporte → micrófono → Continuar → No permitir (dos veces) → micrófono de nuevo | SnackBar *"Permiso de Micrófono bloqueado. Habilítalo en Ajustes"* con la acción **Ajustes** | `14_bloqueado.png` |
| 15 | **Ir a Ajustes** | Tocar **Ajustes** | Se abre *Información de la app → Permisos* | `15_ajustes.png` |
| 16 | Reporte 100 % manual | Nuevo reporte → **Ahora no** en todo → teclear folio, elegir edificio, escribir observaciones → Guardar | El reporte se guarda sin conceder ningún permiso | `16_reporte_manual.png` |
| 17 | Estado de permisos | Ícono 🛡 de la pantalla principal | Chips Concedido / Bloqueado / Automático, y Galería *"No requiere"* | `17_permisos.png` |

## C. Conclusión

La app pide cada permiso **solo en el momento de uso**, explica su propósito antes del prompt
nativo, respeta la negativa del usuario sin insistir, guía a Ajustes ante un bloqueo permanente
y permite completar el reporte por vías manuales. Con esto cumple las políticas de Google Play
y Apple App Store revisadas en la sesión.
