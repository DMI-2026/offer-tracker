# Cómo correr la app web en local (apps/web/docs/despliegue.md)

La app web es estática (`index.html`, `css/` y `js/`). No necesita `npm install`
ni compilación: se sirve con cualquier servidor HTTP local.

## Requisitos

- Python 3 (viene con macOS y Linux; en Windows se instala desde python.org), o
- Node.js 18 o superior con `npx`.

No abras `index.html` con doble clic (`file://`): el service worker no se
registra ahí, las rutas relativas cambian y el navegador bloquea parte de las
peticiones.

## Pasos

1. Abre una terminal en la carpeta de la app:

   ```bash
   cd apps/web
   ```

2. Sirve el contenido en el puerto 8095:

   ```bash
   python3 -m http.server 8095
   ```

   En Windows el comando suele ser:

   ```powershell
   python -m http.server 8095
   ```

3. Abre `http://localhost:8095` en el navegador.

4. Para detener el servidor, `Ctrl+C` en la terminal.

## Si el puerto está ocupado

```bash
python3 -m http.server 8096
```

y abre `http://localhost:8096`. El puerto es libre; solo debe coincidir con la
URL que abras.

También puedes usar Node si no tienes Python:

```bash
npx serve apps/web -l 8095
```

## Comprobar que quedó bien

1. La consola del navegador no muestra errores.
2. DevTools → Application → Service Workers: `sw.js` aparece como *activated*.
3. DevTools → Application → Manifest: nombre, colores e iconos 192 y 512.
4. La portada muestra las ofertas de `datos/ofertas.json` y escribir una
   palabra de alguna de ellas en el buscador filtra las tarjetas.

## Service worker y HTTPS

`localhost` cuenta como contexto seguro, por eso el registro funciona ahí. Si
abres la app desde otro equipo con `http://192.168.x.x:8095`, el navegador **no**
registra el service worker porque no es HTTPS. Para probar en un teléfono de la
red local usa un túnel HTTPS o `npx serve` con certificado; para la demo basta
`localhost` en el mismo equipo.

## Verificación del repositorio

Antes de subir cambios:

```bash
bash scripts/check.sh
```

Ese comando corre `dart format`, `flutter analyze` y las pruebas de Flutter, de
la API, del script de ofertas y de la web (`node --check` de los `.js` y
`node --test` en `apps/web`). Para correr solo las de la web:

```bash
cd apps/web && node --test
```

## Login real (Firebase)

La web no usa el SDK de Firebase. La publicada tiene `CAZA_API_URL`
(`https://cazaofertas.duckdns.org`, D-11), así que registro, inicio de sesión,
recuperación, verificación y cierre pasan por `/api/auth/*` de la API, que
habla con Firebase Auth; solo la renovación del token va directo a
`securetoken.googleapis.com`. Con `CAZA_API_URL = ''` la web llama a Firebase
Auth por REST. Para que funcione en producción, en la consola de Firebase:

1. Authentication → Sign-in method → **Email/Password** habilitado.
2. Authentication → Settings → **Authorized domains**: agrega el dominio donde
   se sirve la web (por ejemplo `dmi-2026.github.io`).
3. Authentication → Settings → **Password policy**: mínimo 10, mayúscula,
   minúscula, número y símbolo (la app también lo valida; la política del
   servidor evita saltarse la validación del navegador).
4. Authentication → Templates: en `offer-tracker-10c` Firebase no deja
   editarlas; se usan las genéricas en español (D-12, `docs/correos-firebase.md`).

La API key de Firebase en `js/config.js` es pública (así funciona Firebase);
los permisos reales están en Auth y Firestore (el proyecto no usa Storage, D-13).
