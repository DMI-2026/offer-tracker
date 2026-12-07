# apps/api

Backend del proyecto: **Node.js + Express** (D-03 del SOW).

Por qué: el equipo ya conoce JavaScript, es liviano (corre en un contenedor
Docker de 256 MB en la VM de Oracle, D-11) y deja separar la lógica de negocio
(comparación de precios y alertas) en un solo lugar, en vez de que la app hable
directo con cada tienda.

Cómo se arranca:

    cd apps/api
    npm ci
    cp .env.example .env   # valores de desarrollo; arranca tal cual
    npm start              # servidor en http://localhost:3000

Para desarrollo con reinicio automático se usa `npm run dev`; las pruebas, con
`npm test` (`node --test`).

## Rutas

| Método y ruta | Sesión | Qué hace |
|---|---|---|
| `GET /api/salud` | No | `{estado: "ok", servicio: "cazaofertas-api"}`; lo usa el `HEALTHCHECK` del contenedor. |
| `GET /api/productos?q=` | No | Ofertas que coinciden con `q` (máx. 10 con `promodescuentos`), de menor a mayor precio: `{consulta, total, ofertas, fuente, aviso?}`. `fuente` es `promodescuentos` (ofertas reales de `OFERTAS_JSON`), `proveedor`/`proveedor-cache` (modo `generico`) o `catalogo-simulado` (ejemplo, siempre con `aviso`, solo fuera de producción). En producción, sin `ofertas.json` válido responde **503 `SIN_DATOS`**. |
| `GET /api/productos/:id/historial` | No | Historial real de precios por día, leído de `HISTORIAL_JSON`: `{productoId, fuente, historial: [{fecha: "AAAA-MM-DD", precioCentavos}], actualizadoEn?}`. `:id` es la clave de Promodescuentos (`1216073`) o el id de oferta de `/api/productos` (`po-1216073`; también el formato anterior `r7-1216073`). Sin archivo o sin serie: `historial: []` y `fuente: "sin-historial"`; con datos, `fuente: "historial-real"`. Nunca se inventan puntos. |
| `GET /api/alertas` | Token | Alertas del usuario del token (nunca las de otro): `{total, alertas}`. |
| `POST /api/alertas` | Token y correo verificado | Crea una alerta `{productoId, montoObjetivoCentavos, moneda?: "MXN"}` en la primera ranura libre `{uid}_0`…`{uid}_49` (C-21). 201 con la alerta; 400 `VALIDACION`; 403 `CORREO_NO_VERIFICADO`; 409 `LIMITE_ALERTAS` con las 50 ocupadas; 503 `ALERTAS_NO_DISPONIBLE` si Firestore falla (no guarda nada). Con `AVISOS_ALERTAS=1` la API evalúa las alertas activas cada 30 minutos y avisa por FCM (ver «Avisos push de alertas»). |
| `POST /api/auth/registro` | No | Crea la cuenta (`nombre`, `correo`, `contrasena`) y envía el correo de verificación (`verificacionEnviada`); con `ALERTAS_DB=firestore` crea el perfil `usuarios/{uid}` (M-08). |
| `POST /api/auth/login` | No | Inicia sesión (`correo`, `contrasena`); misma respuesta si la cuenta no existe o la contraseña está mal. Crea el perfil si falta, sin pisar uno existente (M-08). |
| `POST /api/auth/recuperar` | No | Envía el enlace para cambiar la contraseña; misma respuesta exista o no el correo. |
| `GET /api/auth/yo` | Token | `{uid, correo, correoVerificado}` (lee el perfil actual en Firebase). |
| `POST /api/auth/verificar` | Token | Reenvía el correo de verificación. |
| `POST /api/auth/cerrar` | Token | Revoca los tokens de refresco del usuario. |

«Token» es `Authorization: Bearer <ID token de Firebase>`. Sin token, 401; si
Firebase no responde al verificarlo, 503 (no 401), para que el cliente no
cierre la sesión por una caída de red. Cualquier otra ruta responde 404 en JSON.

Errores: `{error, codigo}`. Solo los errores de dominio públicos (`AppError`)
llevan su mensaje y su código; cualquier otro error responde un mensaje
genérico por estado (`Solicitud inválida.`, `Error interno.`…) con código
`ERROR`, sin detalles internos.

## Seguridad y límites

- **CORS** solo para `https://dmi-2026.github.io` (la web en GitHub Pages), los
  orígenes de `CORS_ORIGINS` y, fuera de producción, `http://localhost:8092`,
  `http://127.0.0.1:8092`, `http://localhost:8095` y `http://127.0.0.1:8095`.
- Rate limit en memoria por IP y por minuto: global, productos, alertas y auth
  (`RATE_LIMIT_*`).
- Cuerpo JSON máximo 16 KB; timeouts de cabeceras y request.
- En producción (`NODE_ENV=production`) es **obligatorio** declarar
  `TRUST_PROXY`: `1` detrás de un proxy inverso (Caddy en el servidor de
  Oracle) para que el límite use la IP real, `0` si la API está expuesta
  directo. Sin él, la API no arranca. En producción tampoco se aceptan los
  orígenes `localhost` en CORS ni se sirve el catálogo de ejemplo.
- Las alertas se guardan en Firestore con `ALERTAS_DB=firestore` (cuenta de
  servicio: `FIREBASE_SERVICE_ACCOUNT_FILE`, un archivo de solo lectura, o
  `FIREBASE_SERVICE_ACCOUNT_JSON`; no las dos), con el mismo documento e ID de
  ranura que la app; la escritura usa `create()`, así que nunca pisa una
  ranura que la app ocupó. Sin `ALERTAS_DB` quedan en memoria o en
  `ALERTAS_JSON`, solo para desarrollo. Tope de 50 por usuario y 5000 en
  total; solo MXN (M-07).

## Variables

`.env.example` lista todas las que lee `src/` con valores de desarrollo (una
prueba lo exige); en el servidor se definen en `despliegue/docker-compose.yml`
y `despliegue/.env.example`.

| Variable | Para qué | Desarrollo | Servidor |
|---|---|---|---|
| `NODE_ENV` | `production` activa las reglas de producción | `development` | `production` |
| `PORT` | Puerto HTTP | `3000` | `3000` |
| `TRUST_PROXY` | `1` detrás de proxy, `0` directo | vacía | `1` |
| `CORS_ORIGINS` | Orígenes extra, separados por coma | vacía | opcional |
| `RATE_LIMIT_GLOBAL`, `_PRODUCTOS`, `_ALERTAS`, `_AUTH` | Peticiones por minuto | 120 / 60 / 30 / 12 | igual |
| `PRECIOS_PROVEEDOR` | `promodescuentos` o `generico` | `promodescuentos` | `promodescuentos` |
| `OFERTAS_JSON` | Ofertas reales (`scripts/actualizar-ofertas.mjs`) | vacía = `apps/web/datos/ofertas.json` | `/datos/ofertas.json` |
| `HISTORIAL_JSON` | Historial real por día | vacía = `apps/web/datos/historial.json` | `/datos/historial.json` |
| `PRECIOS_API_URL`, `PRECIOS_API_KEY`, `PRECIOS_TIMEOUT_MS`, `PRECIOS_CACHE_TTL_MS` | Solo modo `generico` (desarrollo o un proveedor futuro) | vacías, 5000, 300000 | no se usan |
| `FIREBASE_SERVICE_ACCOUNT_FILE` / `_JSON` | Cuenta de servicio (una de las dos) | vacías | `FILE=/run/secrets/firebase` |
| `FIREBASE_WEB_API_KEY` | Puente `/api/auth/*` | vacía | la del proyecto |
| `ALERTAS_DB` | `firestore` o vacía (modo local) | vacía | `firestore` |
| `ALERTAS_JSON` | Solo modo local: archivo de alertas | vacía = memoria | no se usa |

`OFERTAS_JSON` e `HISTORIAL_JSON` se vuelven a leer solo cuando cambia la fecha
de modificación del archivo. `API_BASE_URL` no es de la API: es el
`--dart-define` de la app Flutter (ver `apps/mobile/README.md`).

### Puente de autenticación (opcional)

Si la web configura `window.CAZA_API_URL`, usa `/api/auth/registro`, `/login`,
`/recuperar`, `/verificar`, `/yo` y `/cerrar`. El backend valida correo,
contraseña y nombre, aplica rate limit y habla con Firebase Identity Toolkit
con `FIREBASE_WEB_API_KEY`; Firebase sigue guardando el hash y aplicando sus
límites. Sin esa variable, la web usa Firebase directo.

Con `ALERTAS_DB=firestore`, el registro crea el perfil `usuarios/{uid}`
(`{correo, nombre}`, el mismo documento que escribe la app) y el login lo crea
si falta, así también se completan las cuentas web anteriores; nunca pisa un
perfil existente (M-08). El nombre del login sale del `displayName` de
Firebase (vacío si no hay); el nombre se recorta a 60 y un correo inválido no
se escribe. Si Firestore falla o tarda más de 5 s, la respuesta de
`/api/auth/*` no cambia (201/200) y el log solo lleva el código del error, sin
correo ni uid. Sin esa variable no se intenta conectar.

### Avisos push de alertas (FCM)

Con `AVISOS_ALERTAS=1` y `ALERTAS_DB=firestore`, `src/index.js` programa
`evaluarAlertas` (`src/servicios/avisosServicio.js`): la primera corrida un
minuto después de arrancar y luego cada `AVISOS_INTERVALO_MIN` minutos (30 por
defecto, de 5 a 1440), sin solapar corridas, sin retener el proceso y
deteniéndose con SIGTERM. Cada corrida:

1. Lee `OFERTAS_JSON` (misma caché por mtime que la búsqueda) y hasta 500
   alertas con `activa == true`.
2. Una alerta coincide con una oferta si todas las palabras de su término (sin
   acentos ni mayúsculas, de dos letras o más) aparecen como palabras del
   título (también en plural con -s/-es), la oferta está en MXN y su precio es
   igual o menor al objetivo. Elige la más barata.
3. No avisa si `avisos/{alertaId}` ya tiene la misma oferta (`clave`) con
   precio igual o menor, ni si el último aviso fue hace menos de 12 horas, ni
   si la cuenta no tiene `dispositivos/{uid}`.
4. Envía con `getMessaging().send` (canal Android `avisos_precio`, prioridad
   alta; `data.alerta` y `data.enlace` si es https) y guarda `avisos/{alertaId}`.
   Hasta 200 envíos por corrida.
5. Si FCM rechaza el token, borra `dispositivos/{uid}`; otro error solo se
   registra con su código y la corrida sigue.

El log de cada corrida es una línea con conteos, sin uid, correo, término ni
token: `[avisos] evaluadas=12 enviadas=1 fallidas=0`. Si falta la credencial o
`ofertas.json`, registra `[avisos] corrida fallida: <código>` y la API sigue
respondiendo. La cuenta de servicio necesita el rol *Firebase Cloud Messaging
API Admin*.

### Despliegue

`Dockerfile` y `despliegue/` (Compose, sitio de Caddy y actualización de
`ofertas.json` e `historial.json`) para el servidor de Oracle; guía en
`docs/despliegue-oracle.md` (D-11).
