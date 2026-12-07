# apps/api

Backend del proyecto: **Node.js + Express** (D-03 del SOW).

Por qué: el equipo ya conoce JavaScript, es liviano para correr en el plan gratuito de Render y deja separar la lógica de negocio (comparación de precios y alertas) en un solo lugar, en vez de que la app hable directo con cada tienda.

Cómo se arranca:

    cd apps/api
    npm ci
    npm start        # servidor en http://localhost:3000

Para desarrollo con reinicio automático se usa `npm run dev`.

Endpoints previstos (fase 1):

- `GET /api/productos?q=` — busca un producto y devuelve las ofertas por tienda.
- `GET /api/productos/:id/historial` — precios históricos para la gráfica.
- `POST /api/alertas` — registra una alerta de bajada de precio; la API la evalúa cada 30 minutos y avisa por FCM (ver «Avisos push de alertas»).

## Seguridad y límites

- CORS solo para los orígenes de `CORS_ORIGINS` (y los locales por defecto).
- Rate limit en memoria por IP: global, productos y alertas (`RATE_LIMIT_*`).
- Cuerpo JSON máximo 16 KB; timeouts de cabeceras y request.
- `/api/alertas` exige token de Firebase verificado (y revisa revocación).
- Los errores internos no devuelven rutas ni detalles al cliente.
- En producción (`NODE_ENV=production`) es **obligatorio** declarar `TRUST_PROXY`: `1` detrás de un proxy (Render/Heroku) para que el límite use la IP real, `0` si la API está expuesta directo. Sin él, la API no arranca. En producción tampoco se aceptan los orígenes `localhost` en CORS.
- Crear alertas exige correo verificado (403 `CORREO_NO_VERIFICADO`); consultarlas no.
- Si Firebase no responde al verificar un token, la API devuelve 503 (no 401), para que el cliente no cierre la sesión por una caída de red.
- Las alertas se guardan en Firestore con `ALERTAS_DB=firestore` (usa la misma cuenta de servicio: `FIREBASE_SERVICE_ACCOUNT_FILE`, un archivo de solo lectura, o `FIREBASE_SERVICE_ACCOUNT_JSON`; no las dos); sin esa variable quedan en memoria o en `ALERTAS_JSON`, solo para desarrollo. Tope de 50 por usuario; solo MXN (M-07). Si Firestore falla, responde 503 y no guarda nada.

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
ofertas) para el servidor de Oracle; guía en `docs/despliegue-oracle.md` (D-11).
