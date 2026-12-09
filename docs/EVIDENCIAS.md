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
flutter test      → 00:01 +5: All tests passed!
```

| Prueba | Resultado |
|---|---|
| El diálogo informativo ofrece "Ahora no" y devuelve `false` | ✅ |
| Con rechazo previo muestra el aviso y "Continuar" devuelve `true` | ✅ |
| Cada permiso peligroso tiene justificación y plan alternativo | ✅ |
| El reporte se serializa y deserializa sin perder datos | ✅ |
| Si el permiso se niega se muestra la opción alternativa (y "Abrir Ajustes" si está bloqueado) | ✅ |
| `aapt dump permissions` del APK: solo los permisos de la matriz | ✅ |

## B. Pruebas manuales en el dispositivo

| # | Escenario | Pasos | Resultado esperado | Captura |
|---|---|---|---|---|
| 01 | Inicio sin avalancha | Abrir la app recién instalada | Lista vacía *"Aún no hay reportes"*; ningún prompt | `01_inicio.png` |
| 02 | Formulario | **Nuevo reporte** | Secciones: Folio (QR), Ubicación (GPS / edificio), Observaciones (micrófono), Evidencias (foto / galería), Responsable (contactos) | `02_formulario.png` |
| 03 | Diálogo educativo | Tocar el ícono **QR** | *"Acceso a Cámara Requerido"* con **Ahora no / Continuar** | `03_dialogo_camara.png` |
| 04 | **"Ahora no" → otra opción** | Tocar **Ahora no** | Panel *"Sin acceso a Cámara"* con **Escribir el folio manualmente** | `04_alternativa_qr.png` |
| 05 | Prompt nativo | QR → **Continuar** | Diálogo del sistema Android | `05_prompt_camara.png` |
| 06 | **Aprobado: QR** | **Mientras se usa la app** → apuntar a un QR | Se abre el escáner y el folio se llena (*"Leído desde código QR"*) | `06_qr.png`, `06b_folio_qr.png` |
| 07 | **Rechazado: GPS** | **Usar GPS** → Continuar → **No permitir** | Panel *"Sin acceso a Ubicación (GPS)"* con **Seleccionar el edificio manualmente** | `07_gps_rechazado.png` |
| 08 | Rationale | **Usar GPS** otra vez | El diálogo muestra *"Antes rechazaste este permiso…"* | `08_rationale.png` |
| 09 | Ubicación aproximada | Continuar → **Aproximada** → Mientras se usa la app | Coordenadas con *"±… m · Ubicación aproximada"* | `09_gps_aproximada.png` |
| 10 | Dictado | **Micrófono** → Continuar → Permitir → hablar | El texto aparece en Observaciones | `10_dictado.png` |
| 11 | Foto de evidencia | **Tomar foto** | Se abre la cámara y aparece la miniatura | `11_foto.png` |
| 12 | **Galería: pide permiso** | **Galería** → Continuar | Prompt *"¿Permitir acceso a fotos?"* con *Seleccionar fotos / Permitir todo / No permitir* | `12_prompt_fotos.png` |
| 13 | **Galería rechazada → otra opción** | **No permitir** | Panel *"Sin acceso a Fotos (Galería)"* con **Tomar la foto con la cámara** y **Describir la evidencia por texto** | `13_alternativa_galeria.png` |
| 14 | Acceso limitado (Android 14+) | Galería → **Seleccionar fotos** | Se aceptan solo las fotos elegidas | `14_fotos_limitado.png` |
| 15 | **Contactos: pide permiso** | **Contactos** → Continuar → Permitir | Lista de la agenda con buscador; nombre y dato se llenan (*"Elegido de la agenda"*) | `15_contactos.png` |
| 16 | **Contactos rechazados → otra opción** | (tras `pm clear`) Contactos → Continuar → **No permitir** | Panel con **Escribir nombre y teléfono/correo** | `16_alternativa_contactos.png` |
| 17 | **Rechazo permanente** | Rechazar un permiso dos veces y volver a tocar su botón | Panel *"Permiso de … bloqueado"* con la opción alternativa y **Abrir Ajustes y activar el permiso** | `17_bloqueado.png` |
| 18 | **Ir a Ajustes** | Tocar **Abrir Ajustes…** | Se abre *Información de la app → Permisos* | `18_ajustes.png` |
| 19 | Guardar reporte | **Guardar reporte** | SnackBar *"Reporte … guardado. Pendiente de sincronizar."* y el reporte aparece en la lista | `19_guardado.png` |
| 20 | Detalle | Tocar el reporte | Folio (QR/Manual), coordenadas, edificio, observaciones, fotos y responsable | `20_detalle.png` |
| 21 | Reporte 100 % manual | **Ahora no** en todo → llenar a mano → Guardar | El reporte se guarda sin conceder ningún permiso | `21_reporte_manual.png` |
| 22 | Estado de permisos | Ícono 🛡 de la pantalla principal | Chips Concedido / Limitado / Bloqueado / Automático | `22_permisos.png` |

## C. Conclusión

La app pide cada permiso **solo en el momento de uso** y explica su propósito antes del prompt
nativo. Cuando el usuario no lo concede, **muestra otra opción** para completar el dato y, si está
bloqueado, guía a Ajustes. Con esto cumple las políticas de Google Play y Apple App Store revisadas
en la sesión.
