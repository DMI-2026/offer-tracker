# Evidencia en dispositivo físico (H6)

> El enunciado exige teléfono real para P1 y P2; el emulador solo sirve para
> desarrollar. Este protocolo deja lista la captura de los tres estados.

## 1. APK para instalar

| Campo | Valor |
| --- | --- |
| Archivo | `C:\Users\Lalo Aleman\Desktop\Cazaofertas-evidencia.apk` |
| Tipo | Debug (para pruebas con API local por USB) |
| Versión | `1.0.0+1` |
| SHA-256 | `729A1DF6F276B64EDEDB9E93B45742CD698E589EF7A246D7A7D5475A4C382F21` |
| API usada | `http://localhost:3300` con `adb reverse` |

### Instalación

1. Copia el APK al celular (USB, correo, Drive, etc.).
2. En el celular: **Ajustes → Seguridad → Instalar apps desconocidas** (permite al navegador/gestor de archivos).
3. Abre el APK e instala.
4. Para que la API funcione, con el celular conectado por USB con **Depuración USB** activada:

```powershell
adb devices -l
adb reverse tcp:3300 tcp:3300
```

5. En la PC debe estar corriendo:

```powershell
cd apps\api
npm start
```

> Si no conectas el USB, la app seguirá funcionando en modo offline/catálogo local, pero la búsqueda contra la API no responderá. Para una demo sin cable haría falta publicar la API en HTTPS.

## 2. Capturas obligatorias

Guarda las imágenes en esta carpeta con estos nombres.

### P1 · Cámara / galería

Ruta: **Reportes → Tomar foto / Elegir de galería**

|Estado|Qué hacer|Archivo|
|---|---|---|
|Concedido|Aceptar el permiso y tomar foto|`P1-concedido.png`|
|Denegado|Elegir «Ahora no» en el diálogo|`P1-denegado.png`|
|Denegado permanentemente|Marcar «No volver a preguntar» y rechazar; debe aparecer «Permiso bloqueado» y «Abrir ajustes»|`P1-permanente.png`|

### P2 · Ubicación

Ruta: **Reportes → Usar mi ubicación**

|Estado|Qué hacer|Archivo|
|---|---|---|
|Concedido|Aceptar «Usar tu ubicación»|`P2-concedido.png`|
|Denegado|Rechazar; debe ofrecer zona manual|`P2-denegado.png`|
|Denegado permanentemente|Bloquear desde ajustes y volver; debe explicar cómo activarlo|`P2-permanente.png`|
|Servicio apagado|Apagar el GPS del celular y tocar el botón|`P2-servicio-apagado.png`|

### P3 · Notificaciones

Ruta: **Cuenta → Ajustes → Recordatorio de precios**

|Estado|Qué hacer|Archivo|
|---|---|---|
|Concedido|Activar el interruptor y enviar recordatorio de prueba|`P3-concedido.png`|
|Denegado|Rechazar el permiso; interruptor queda apagado|`P3-denegado.png`|
|Denegado permanentemente|Bloquear notificaciones del sistema y volver|`P3-permanente.png`|

### O1 · Biometría

Ruta: **Reportes → Guardar reporte**

|Estado|Qué hacer|Archivo|
|---|---|---|
|Concedido|Confirmar con huella/Face|`O1-concedido.png`|
|Sin biometría|Usar el fallback de PIN|`O1-alternativa.png`|

### O2 · Escáner

Ruta: **Reportes → Escanear código**

|Estado|Qué hacer|Archivo|
|---|---|---|
|Concedido|Escanear un código real y ver el producto cargado|`O2-concedido.png`|
|Denegado|Rechazar cámara y escribir el producto manualmente|`O2-denegado.png`|

## 3. Manifiesto fusionado del release

Del APK de release firmado:

```powershell
& "C:\Users\Lalo Aleman\AppData\Local\Android\Sdk\build-tools\36.0.0\aapt2.exe" dump badging `
  "apps\mobile\build\app\outputs\flutter-apk\app-release.apk" | Select-String "uses-permission"
```

Deben aparecer solo los permisos usados: cámara, ubicación aproximada, notificaciones, biométrico e internet. **No** deben aparecer `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `READ_CONTACTS`, `CALL_PHONE` ni `ACCESS_BACKGROUND_LOCATION`.

Guarda la salida en `manifest-release.txt`.

## 4. Checklist final

- [ ] APK instalado en celular limpio
- [ ] P1: 3 capturas
- [ ] P2: 3 capturas + servicio apagado
- [ ] P3: 3 capturas
- [ ] O1: 2 capturas
- [ ] O2: 2 capturas
- [ ] `manifest-release.txt` generado
- [ ] Tabla completada en `docs/permisos.md`
