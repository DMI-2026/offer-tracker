# Correos de cuenta y página de acción (docs/correos-firebase.md)

Firebase Auth manda dos correos: restablecer la contraseña y verificar el
correo. Esta guía explica qué ya hace el código y qué falta configurar en la
consola.

## Qué ya hace el código

- La web, la API y la app piden los correos con idioma español
  (`X-Firebase-Locale: es` en REST, `setLanguageCode('es')` en Flutter).
  Firebase usa entonces su plantilla en español y el enlace abre su página con
  `lang=es`. Esto funciona sin tocar la consola, siempre que la plantilla no se
  haya personalizado en otro idioma.
- `apps/web/accion.html` es una página propia, con el diseño de Cazaofertas,
  para los enlaces de esos correos:
  - **Restablecer contraseña** (`mode=resetPassword`): comprueba el enlace,
    muestra el correo y pide la contraseña nueva dos veces. Aplica la misma
    regla que el registro (10–64 caracteres, mayúscula, minúscula, número y
    símbolo, y sin el correo) **antes** de mandarla a Firebase. La página de
    Firebase aplica la *Password policy* del proyecto (activa desde el
    2026-12-06), pero no pide la contraseña dos veces ni explica la regla.
  - **Verificar correo** (`mode=verifyEmail`), **recuperar correo**
    (`mode=recoverEmail`) y **cambio de correo** (`mode=verifyAndChangeEmail`).
  - Si el enlace venció o ya se usó, lo explica y dice dónde pedir otro.
  - No manda el código del enlace a terceros (`referrer` desactivado, CSP que
    solo permite hablar con `identitytoolkit.googleapis.com`) y no se indexa.
- El despliegue de Pages publica `accion.html`. Una prueba falla si alguna
  página HTML de `apps/web` queda fuera del despliegue.

## Qué falta en la consola (Authentication → Templates)

Hace falta acceso al proyecto `offer-tracker-10c`. La guía paso a paso para
quien lo tenga, con el estado actual, está en
[`docs/tareas-consola.md`](tareas-consola.md) (tarea 3).

El 2026-12-06 se intentó aplicar el idioma, la URL de acción, el remitente y
el asunto tanto con la API de administración (`admin/v2/projects/…/config`,
donde Firebase respondió `EMAIL_TEMPLATE_UPDATE_NOT_ALLOWED`) como desde la
consola de Firebase, que también muestra el bloqueo a nivel de proyecto (*«Por
el momento, no se pueden actualizar las plantillas de correo electrónico de
este proyecto»*). Mientras ese candado siga activo, los correos llegan en
español (el código pide `es`) con el texto y la página genéricos de Firebase,
pero respaldados por la *Password policy* ya activada en consola (10–64
caracteres, mayúscula, minúscula, número y símbolo).

**Decisión D-12:** se acepta así. No se monta un proveedor de correo propio
solo por el diseño. `accion.html` se queda publicada y probada para cuando
Firebase quite el bloqueo; entonces bastan los pasos de abajo.

1. **Idioma de la plantilla:** *Template language* → Español (ya quedó en
   `es` el 2026-12-06).
2. **Nombre del remitente:** `Cazaofertas`. El remitente sigue siendo
   `noreply@offer-tracker-10c.firebaseapp.com`; un dominio propio requiere DNS.
3. **URL de acción personalizada:** en cualquier plantilla, *Customize action
   URL* →

   ```
   https://dmi-2026.github.io/offer-tracker/accion.html
   ```

   Aplica a todos los correos. Revisa que `dmi-2026.github.io` esté en
   *Authentication → Settings → Authorized domains*. Si la web cambia de
   hosting (pendiente de decidir), actualiza esta URL.
4. **Restablecer contraseña:** asunto y mensaje de abajo.
5. **Verificación de correo:** asunto y mensaje de abajo. Si la consola no deja
   editar el mensaje de esta plantilla, basta con el idioma español.
6. **Probar:** pide «¿Olvidaste tu contraseña?» con tu cuenta, abre el enlace y
   confirma que abre `accion.html`, que rechaza `abcdef` y que acepta una
   contraseña válida.

### Restablecer contraseña

Asunto:

```
Restablece tu contraseña de Cazaofertas
```

Mensaje (HTML; `%LINK%` y `%EMAIL%` los reemplaza Firebase):

```html
<div style="font-family:Arial,Helvetica,sans-serif;max-width:480px;margin:0 auto;color:#1C1B18">
  <p style="font-size:22px;font-weight:800;margin:0 0 20px">Caza<span style="background:#FFD84D;border-radius:6px;padding:0 6px">ofertas</span></p>
  <p style="font-size:16px;margin:0 0 12px">Hola:</p>
  <p style="font-size:15px;line-height:1.5;margin:0 0 20px">Recibimos una solicitud para restablecer la contraseña de <strong>%EMAIL%</strong>. Toca el botón para crear una nueva:</p>
  <p style="margin:0 0 24px"><a href="%LINK%" style="display:inline-block;background:#FFD84D;color:#1C1B18;font-weight:700;text-decoration:none;padding:14px 24px;border-radius:999px">Crear contraseña nueva</a></p>
  <p style="font-size:13px;line-height:1.5;color:#6E6A60;margin:0 0 8px">El enlace vence en una hora y solo sirve una vez.</p>
  <p style="font-size:13px;line-height:1.5;color:#6E6A60;margin:0">Si no lo pediste, ignora este correo: tu contraseña no cambia.</p>
</div>
```

### Verificación de correo

Asunto:

```
Confirma tu correo en Cazaofertas
```

Mensaje:

```html
<div style="font-family:Arial,Helvetica,sans-serif;max-width:480px;margin:0 auto;color:#1C1B18">
  <p style="font-size:22px;font-weight:800;margin:0 0 20px">Caza<span style="background:#FFD84D;border-radius:6px;padding:0 6px">ofertas</span></p>
  <p style="font-size:16px;margin:0 0 12px">Hola:</p>
  <p style="font-size:15px;line-height:1.5;margin:0 0 20px">Confirma que <strong>%EMAIL%</strong> es tu correo para poder guardar reportes y alertas:</p>
  <p style="margin:0 0 24px"><a href="%LINK%" style="display:inline-block;background:#FFD84D;color:#1C1B18;font-weight:700;text-decoration:none;padding:14px 24px;border-radius:999px">Confirmar correo</a></p>
  <p style="font-size:13px;line-height:1.5;color:#6E6A60;margin:0">Si no creaste una cuenta en Cazaofertas, ignora este correo.</p>
</div>
```
