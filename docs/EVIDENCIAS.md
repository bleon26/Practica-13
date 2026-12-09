# Evidencia de Pruebas · Runtime Permissions

Dispositivo de prueba: ______________________ · Android ____ (API ____)
Fecha: ____ / ____ / ______

Guarda cada captura en `docs/evidencias/` con el nombre indicado. Para capturar desde la PC
con el teléfono conectado:

```bash
adb exec-out screencap -p > docs/evidencias/01_inicio.png
```

Para volver a empezar las pruebas desde cero (todos los permisos sin conceder):

```bash
adb shell pm clear mx.edu.utxj.permisos_app
```

## A. Pruebas automatizadas

```
flutter analyze   → No issues found!
flutter test      → 00:00 +3: All tests passed!
```

| Prueba | Resultado |
|---|---|
| El diálogo informativo ofrece "Ahora no" y devuelve `false` | ✅ |
| Con rechazo previo muestra el aviso y "Continuar" devuelve `true` | ✅ |
| Cada permiso peligroso tiene justificación y plan alternativo | ✅ |
| `aapt dump permissions` del APK: solo los permisos de la matriz | ✅ |

## B. Pruebas manuales (capturas)

| # | Escenario | Pasos | Resultado esperado | Captura |
|---|---|---|---|---|
| 01 | Inicio sin avalancha | Abrir la app recién instalada | No aparece ningún prompt; todas las tarjetas dicen **"Sin conceder"**; Internet dice **"Automático"** | `01_inicio.png` |
| 02 | Diálogo educativo | Cámara → **Usar** | Diálogo *"Acceso a Cámara Requerido"* con **Ahora no / Continuar** | `02_dialogo_camara.png` |
| 03 | Cancelar sin coerción | Tocar **Ahora no** | No se lanza el prompt del sistema; se abre **Modo alternativo** con *Folio del equipo* | `03_ahora_no_alternativo.png` |
| 04 | Prompt nativo | Cámara → Usar → **Continuar** | Aparece el diálogo del sistema Android | `04_prompt_sistema.png` |
| 05 | **Flujo aprobado** | En el prompt tocar **Mientras se usa la app** | Pantalla *"Permiso concedido · Escáner QR activo"*; al volver, el chip dice **Concedido** | `05_aprobado.png` |
| 06 | **Flujo rechazado** (temporal) | Micrófono → Usar → Continuar → **No permitir** | SnackBar *"Permiso de Micrófono denegado…"* y modo alternativo *Observaciones (teclado)* | `06_rechazado.png` |
| 07 | Rationale (rechazo previo) | Micrófono → Usar otra vez | El diálogo incluye el aviso *"Antes rechazaste este permiso…"* | `07_rationale.png` |
| 08 | **Rechazo permanente** | En el paso 07 → Continuar → **No permitir** otra vez; luego Micrófono → Usar | Chip **Bloqueado**; SnackBar *"Permiso bloqueado. Habilítalo en Ajustes"* con acción **Ajustes** | `08_bloqueado.png` |
| 09 | **Ir a Ajustes** | Tocar **Ajustes** en el SnackBar | Se abre *Información de la app → Permisos* | `09_ajustes.png` |
| 10 | Revocación externa | En Ajustes revocar Cámara y volver a la app | La app no se cierra; el chip cambia a **Sin conceder** y Cámara vuelve a mostrar el diálogo | `10_revocacion.png` |
| 11 | Ubicación aproximada (Android 12+) | Ubicación → Usar → Continuar → elegir **Aproximada** | El prompt ofrece Precisa/Aproximada; con Aproximada la función se abre | `11_ubicacion_aproximada.png` |
| 12 | Multimedia granular (Android 14+) | Galería → Usar → Continuar → **Seleccionar fotos** | Chip **Limitado** y pantalla *"Acceso limitado concedido"* | `12_fotos_limitado.png` |
| 13 | Degradación elegante | Contactos → Usar → Ahora no → llenar nombre y correo → Guardar | SnackBar *"Dato capturado manualmente. El reporte continúa."* | `13_contactos_manual.png` |

## C. Conclusión

La app pide cada permiso **solo en el momento de uso**, explica su propósito antes del prompt
nativo, respeta la negativa del usuario sin insistir, guía a Ajustes ante un bloqueo permanente
y ofrece en todos los casos una alternativa funcional. Con esto cumple las políticas de Google Play
y Apple App Store revisadas en la sesión.
