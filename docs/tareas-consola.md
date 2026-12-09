# Tareas en la consola de Firebase (docs/tareas-consola.md)

Guía para **quien tenga rol de Propietario o Editor** en el proyecto
`offer-tracker-10c`. El código ya está listo; esto solo se configura en la
consola. Haz las tareas en orden; cada una dice cómo comprobar que quedó y cómo
volver atrás. Si algo no coincide con lo que ves, **detente y avisa** en el
grupo con una captura (sin correos ni contraseñas visibles).

Tiempo total: 30–40 minutos.

## Tercera ronda (2026-12-09): solo queda una cosa

Solo falta la **Tarea 1** (volver a publicar las reglas de Firestore). Las
tareas 2 a 5 ya están hechas; no las repitas. Resumen de la tercera ronda:

1. `git checkout dev && git pull` (debe estar en el commit de la Release
   `v2.1.0` o uno posterior).
2. Publicar `apps/mobile/firestore.rules` con la opción A o B de la Tarea 1.
3. Comprobar que la pestaña Reglas contiene `match /fotos/{id}`,
   `ranuraDeReporte` y `con_foto`.
4. Avisar en el grupo con una captura de la pestaña Reglas (la fecha y la hora
   de publicación se ven arriba) y actualizar la fila «Reglas de Firestore» de
   la tabla de abajo en un PR `docs/<n>-consola`.

Cuenta con rol Propietario o Editor; si no tienes uno, avisa. No cambia nada de
lo que ya publicaste: solo agrega `ranuraDeReporte`, `con_foto` y `fotos`.

## Estado al 2026-12-07

Todas las tareas de la primera (2026-12-06) y segunda ronda (2026-12-07) ya
quedaron aplicadas en `offer-tracker-10c`:

| Ajuste | Estado actual | Meta |
| --- | --- | --- |
| Reglas de Firestore | ✅ Publicadas el 2026-12-07 desde `apps/mobile/firestore.rules` en `dev` (incluye C-21 / `ranuraDeAlerta`, reportes sin `foto_url` por D-13 y `dispositivos` + `avisos` por D-15 / C-22) | La de `apps/mobile/firestore.rules` en `dev` (**pendiente volver a publicar**, tercera ronda: `ranuraDeReporte`, `con_foto` y `fotos`, D-17) |
| Idioma de las plantillas | ✅ `es` (leído con la cuenta de servicio el 2026-12-06; además el código pide `es` en cada correo) | Español |
| URL de acción | ⚠️ Bloqueado en proyecto y aceptado en D-12 (`https://offer-tracker-10c.firebaseapp.com/__/auth/action`) | `https://dmi-2026.github.io/offer-tracker/accion.html` |
| Remitente y asunto | ⚠️ Bloqueado en proyecto y aceptado en D-12 (por defecto `offer-tracker-10c`) | `Cazaofertas` |
| Dominios autorizados | ✅ `localhost`, `offer-tracker-10c.firebaseapp.com`, `offer-tracker-10c.web.app`, `dmi-2026.github.io` | Además `dmi-2026.github.io` |
| Política de contraseñas | ✅ Activa en modo **Exigir**: 10–64, mayúscula, minúscula, número y símbolo (sin forzar actualización al acceder) | 10–64, mayúscula, minúscula, número y símbolo |
| App Check (Android) | ✅ App `mx.edu.utez.cazaofertas` registrada el 2026-12-07 con Play Integrity y el SHA-256 de release; *Aplicar* apagado (*Sin aplicar*) | App registrada con Play Integrity y el SHA-256 de release; *Aplicar* apagado |

Se intentó cambiar el idioma, la URL de acción, el remitente y el asunto tanto
por la API de administración (`EMAIL_TEMPLATE_UPDATE_NOT_ALLOWED`) como desde
la consola de Firebase, donde aparece el aviso: *«Por el momento, no se pueden
actualizar las plantillas de correo electrónico de este proyecto. Para obtener
ayuda para hacer cambios en las plantillas, comunícate con Asistencia de
Firebase»*. Los correos siguen saliendo en español y la política de contraseñas
(tarea 4) ya exige la regla de 10–64 caracteres también en la página genérica
de Firebase.

## Antes de empezar

- [ ] Usa la cuenta de Google que tiene acceso al proyecto. Comprueba en
      https://console.firebase.google.com/project/offer-tracker-10c/settings/iam
      que tu correo aparece como **Propietario** o **Editor**.
- [ ] Tu propia cuenta de Cazaofertas debe tener el correo verificado: con las
      reglas nuevas, una cuenta sin verificar no crea alertas ni reportes.
- [ ] Avisa al equipo: quien tenga instalado un APK anterior debe **desinstalarlo**
      e instalar el de la Release `v2.1.0` (la más reciente, firmada con la
      llave estable del equipo):
      https://github.com/DMI-2026/offer-tracker/releases/latest
      Los APK `apk-*` de CI usan otra llave temporal: no actualizan encima.
      Un APK anterior a D-13 manda `foto_url` y las reglas lo rechazan; uno
      anterior a D-17 sigue funcionando pero no sube fotos.

## Tarea 1 · Publicar las reglas de Firestore

**Qué hace:** activa C-21 (alertas solo con correo verificado y máximo 50 por
usuario) y todas las reglas versionadas en el repositorio.

Opción A, recomendada (usa exactamente el archivo del repositorio). Necesitas
Node 20 o más reciente:

```bash
git clone https://github.com/DMI-2026/offer-tracker.git   # o, si ya lo tienes: git checkout dev && git pull
cd offer-tracker
git checkout dev
npm install -g firebase-tools
firebase login                     # abre el navegador: entra con la cuenta del proyecto
cd apps/mobile
firebase deploy --only firestore:rules
```

Debe terminar con `Deploy complete!`. El proyecto ya está fijado en
`apps/mobile/.firebaserc`; no elijas otro.

Opción B, sin instalar nada:

1. Abre `apps/mobile/firestore.rules` en GitHub, rama `dev`:
   https://github.com/DMI-2026/offer-tracker/blob/dev/apps/mobile/firestore.rules
   y copia todo el contenido (botón *Copy raw file*).
2. Entra a
   https://console.firebase.google.com/project/offer-tracker-10c/firestore/databases/-default-/rules
3. Borra lo que hay, pega y pulsa **Publicar**.

**Comprobar:** en esa misma pestaña busca el texto `ranuraDeAlerta`. Si está, quedó.

**Volver atrás:** en la pestaña Reglas, el panel de la izquierda guarda el
historial; elige la versión anterior y publícala.

**Storage:** no hay nada que hacer. El proyecto no usa Firebase Storage y no
hay reglas de Storage en el repositorio (D-13, D-17): la foto del reporte se
guarda en Firestore (`fotos/{reporteId}`). No crees un bucket ni pases al plan
Blaze.

### Volver a publicar tras fusionar los avisos push

`firestore.rules` suma `dispositivos/{uid}` (token de FCM, solo su dueño) y
`avisos/{id}` (solo la API) (C-22). Hasta que se publiquen, la app no puede
guardar el token y no llega ningún aviso. Después de fusionar el PR en `dev`,
repite la opción A (`firebase deploy --only firestore:rules`) o la B.

**Comprobar:** en la pestaña Reglas busca `match /dispositivos/{uid}`. Si está,
quedó. Las cuentas que ya tenían sesión registran su teléfono al abrir la app
con el permiso de notificaciones concedido.

### Volver a publicar, tercera ronda: fotos en Firestore (D-17)

`firestore.rules` suma `ranuraDeReporte` (tope de 100 reportes, #39), el campo
opcional `con_foto` en `reportes` y la colección `fotos/{id}` (la foto reducida
del reporte, solo su dueño). Hasta que se publiquen, las reglas publicadas
rechazan `con_foto`: la app nueva no puede crear ni editar reportes y no se
puede guardar ninguna foto. Después de fusionar el PR en `dev`, repite la
opción A (`firebase deploy --only firestore:rules`) o la B **antes** de
instalar el APK nuevo.

**Comprobar:** en la pestaña Reglas busca el texto `match /fotos/{id}`. Si
está, quedó. Un APK anterior sigue funcionando (el campo `con_foto` es
opcional), pero no sube fotos.

**Volver atrás:** el historial de la pestaña Reglas; las fotos ya subidas
quedan en la colección `fotos` y se pueden borrar desde la pestaña Datos.

## Tarea 2 · Dominio autorizado

1. Entra a https://console.firebase.google.com/project/offer-tracker-10c/authentication/settings
2. **Dominios autorizados** → **Agregar dominio** → `dmi-2026.github.io` → Agregar.

**Comprobar:** aparece en la lista. **Volver atrás:** el ícono de borrar de esa fila.

## Tarea 3 · Correos en español con la página de Cazaofertas

> **Estado: bloqueada por Firebase y aceptada así (D-12).** Firebase no
> permite editar las plantillas de este proyecto ni por API ni por consola.
> Los correos siguen en español con el texto y la página genéricos de
> Firebase, que ya aplica la política de contraseñas de la tarea 4. Repite
> estos pasos solo si algún día desaparece el aviso de bloqueo.

**Qué hace:** el enlace de «¿Olvidaste tu contraseña?» y de «Verifica tu
correo» abre `accion.html` (diseño de Cazaofertas, pide la contraseña dos
veces y aplica la regla de 10 caracteres) en vez de la página genérica.

1. Entra a https://console.firebase.google.com/project/offer-tracker-10c/authentication/emails
2. Abajo de la lista, **Idioma de la plantilla** → **Español** → Guardar.
3. Abre **Restablecimiento de contraseña** (ícono de lápiz):
   - **Nombre del remitente:** `Cazaofertas`
   - **Asunto:** `Restablece tu contraseña de Cazaofertas`
   - **Mensaje:** si deja editarlo, pega el HTML de «Restablecer contraseña»
     de [`docs/correos-firebase.md`](correos-firebase.md). Si dice que el
     mensaje no se puede editar, déjalo.
   - Abajo: **Personalizar URL de acción** → pega
     `https://dmi-2026.github.io/offer-tracker/accion.html` → Guardar.
     Esta URL aplica a todos los correos.
4. Abre **Verificación de dirección de correo electrónico**: remitente
   `Cazaofertas`, asunto `Confirma tu correo en Cazaofertas` y, si se puede,
   el HTML de «Verificación de correo». Guardar.

**Si la consola no deja guardar** (mensaje de que no se permite actualizar la
plantilla): no insistas, toma captura y avisa. La alternativa de que la API
mande sus propios correos con un proveedor (Brevo, Resend o Gmail) se descartó
en D-12: pide otra cuenta, otra llave en el servidor y más código para ganar
solo el diseño.

**Comprobar:** en https://dmi-2026.github.io/offer-tracker/ → Ingresa →
«¿Olvidaste tu contraseña?» con tu correo. El correo debe venir de
«Cazaofertas» y el enlace debe abrir `dmi-2026.github.io/offer-tracker/accion.html`.
Prueba `abcdef` (debe rechazarla) y luego una contraseña válida.

**Volver atrás:** quita la URL personalizada (vuelve a la de Firebase).

## Tarea 4 · Política de contraseñas

**Qué hace:** que Firebase rechace contraseñas débiles aunque alguien se salte
la web, la app y la API.

1. Entra a https://console.firebase.google.com/project/offer-tracker-10c/authentication/settings
2. **Política de contraseñas**:
   - Modo **Exigir** (*Require enforcement*).
   - Largo mínimo `10`, máximo `64`.
   - Marca mayúscula, minúscula, carácter numérico y no alfanumérico.
   - **No** marques «Forzar la actualización al acceder»: las cuentas que ya
     existen deben poder seguir entrando.
3. Guardar.

**Si pide «Actualizar a Firebase Authentication con Identity Platform» o
activar facturación: detente y avisa.** El proyecto hoy es Firebase Auth
básico (`FIREBASE_AUTH`); la mejora cambia límites y condiciones y la decide
el equipo.

**Comprobar:** al recargar la página, la política sigue en **Exigir** con
esos valores. (La consola, al crear usuarios a mano, puede saltarse la
política; no sirve como prueba.) **Volver atrás:** cambia el modo a
*Notificar* o desactívala.

## Tarea 5 · Registrar la app Android en App Check

**Qué hace:** que la consola mida cuántas peticiones a Firestore llegan desde
la app verificada. **No bloquea nada**: el modo *Aplicar* se queda apagado.

1. Entra a https://console.firebase.google.com/project/offer-tracker-10c/appcheck
   → pestaña **Apps**.
2. En la app Android `mx.edu.utez.cazaofertas` elige **Play Integrity** →
   **Registrar**.
3. Si pide la huella SHA-256 del certificado, pega la de la llave de release:

   ```
   B7:A4:3F:93:85:DA:65:1A:5C:6B:82:04:11:71:6B:64:D6:01:12:A1:3D:E8:81:70:22:C6:82:4E:41:BB:3F:03
   ```

   Si te manda a *Configuración del proyecto → Tus apps → Android →
   Agregar huella digital*, pégala ahí también (SHA-1, por si la pide:
   `32:39:AA:A8:61:D8:F4:E5:CE:49:9A:62:F3:7B:D0:94:0C:D2:4D:5F`).
   Son huellas públicas del certificado, no secretos.
4. Guarda. Si pide vincular con Google Play o activar facturación, **detente
   y avisa**: no es necesario para medir.

**Comprobar:** la app aparece como registrada con Play Integrity y, en la
pestaña **APIs → Cloud Firestore**, el estado sigue en *Sin aplicar*
(*Unenforced*). Es normal que las peticiones del APK instalado a mano salgan
como *no verificadas*: Play Integrity solo reconoce apps instaladas desde
Google Play (`SECURITY.md`, pendiente 3).

**Volver atrás:** en **Apps**, elimina el proveedor de la app.

## Lo que NO hay que hacer

- No descargues llaves de la cuenta `firebase-adminsdk` ni de ninguna cuenta de
  servicio, ni las subas a git o al chat. La API ya tiene la suya (`cazaofertas-api`).
- No actives **Aplicar** (*enforce*) en App Check: el APK se instala a mano,
  Play Integrity no lo reconoce y la app dejaría de leer y escribir en
  Firestore.
- No restrinjas la API key por dominio: la web y la app Android usan la misma
  llave y la app dejaría de funcionar.
- No pases el proyecto al plan Blaze sin acuerdo del equipo.

## Al terminar

Marca en el grupo qué tareas quedaron y la fecha, y actualiza la tabla
«Estado» de arriba en un PR (`docs/<n>-consola`). Cualquier error con captura.
