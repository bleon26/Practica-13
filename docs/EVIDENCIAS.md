# Evidencia de Pruebas · Runtime Permissions

Dispositivo de prueba: **Motorola moto g54 5G · Android 15 (API 35)**
Fecha: 08 / 12 / 2026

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

## B. Pruebas en el dispositivo

Se instaló el APK de release y se probó cada flujo partiendo de todos los permisos revocados.

| # | Escenario | Resultado | Captura |
|---|---|---|---|
| 01 | Abrir la app por primera vez | Lista vacía; ningún permiso solicitado | [01_inicio.jpg](evidencias/01_inicio.jpg) |
| 02 | Nuevo reporte | Formulario con un botón por permiso | [02_formulario.jpg](evidencias/02_formulario.jpg) |
| 03 | Tocar el ícono QR | Diálogo *"Acceso a Cámara Requerido"* | [03_dialogo_camara.jpg](evidencias/03_dialogo_camara.jpg) |
| 04 | "Ahora no" en la cámara | Panel con *"Escribir el folio manualmente"* | [04_alternativa_qr.jpg](evidencias/04_alternativa_qr.jpg) |
| 05 | Tocar "Usar GPS" | Diálogo *"Acceso a Ubicación"* (menciona "Aproximada") | [05_dialogo_ubicacion.jpg](evidencias/05_dialogo_ubicacion.jpg) |
| 06 | No conceder la ubicación | Panel con *"Seleccionar el edificio manualmente"* | [06_alternativa_gps.jpg](evidencias/06_alternativa_gps.jpg) |
| 07 | Tocar el micrófono | Diálogo *"Acceso al Micrófono"* | [07_dialogo_microfono.jpg](evidencias/07_dialogo_microfono.jpg) |
| 08 | No conceder el micrófono | Panel con *"Escribir las observaciones con el teclado"* | [08_alternativa_microfono.jpg](evidencias/08_alternativa_microfono.jpg) |
| 09 | Tocar "Galería" | Diálogo *"Acceso a tus Fotos"* | [09_dialogo_fotos.jpg](evidencias/09_dialogo_fotos.jpg) |
| 10 | No conceder las fotos | Panel con *"Tomar la foto con la cámara"* y *"Describir la evidencia por texto"* | [10_alternativa_galeria.jpg](evidencias/10_alternativa_galeria.jpg) |
| 11 | Tocar "Contactos" | Diálogo *"Acceso a Contactos"* | [11_dialogo_contactos.jpg](evidencias/11_dialogo_contactos.jpg) |
| 12 | No conceder los contactos | Panel con *"Escribir nombre y teléfono/correo"* | [12_alternativa_contactos.jpg](evidencias/12_alternativa_contactos.jpg) |
| 13 | Guardar el reporte | Reporte *230353 · Eléctrico* en la lista, con ubicación y "Pendiente de sincronizar" | [13_reporte_guardado.jpg](evidencias/13_reporte_guardado.jpg) |

Para repetir las pruebas desde cero:

```bash
adb shell pm clear mx.edu.utxj.permisos_app
```

## C. Conclusión

La app pide cada permiso **solo en el momento de uso** y explica su propósito antes del prompt
nativo. Cuando el usuario no lo concede, **muestra otra opción** para completar el dato y, si está
bloqueado, guía a Ajustes. Con esto cumple las políticas de Google Play y Apple App Store revisadas
en la sesión.
