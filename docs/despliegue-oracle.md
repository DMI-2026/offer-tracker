# Despliegue de la API en Oracle Cloud (docs/despliegue-oracle.md)

La API (`apps/api`) corre en Docker en una VM de Oracle Cloud (ARM64, Ubuntu
22.04) que comparte con otro proyecto (D-11). La web sigue en GitHub Pages y
usa la API con `CAZA_API_URL` (`apps/web/js/config.js`, permitida en la CSP de
`index.html`). La app Flutter la usa por defecto en release
(`lib/core/api_url.dart`); `--dart-define=API_BASE_URL` la cambia.

**Plan B:** si el servidor falla, `CAZA_API_URL = ''` devuelve el inicio de
sesión de la web a Firebase Auth directo. Las ofertas de la web no dependen
del servidor (salen de `datos/ofertas.json`, D-14); la búsqueda de la app y
los avisos push sí.

```
GitHub Pages / app ──HTTPS──► cazaofertas.duckdns.org ──► Caddy (80/443, compartido)
                                                             │ red Docker «web»
                                                             ▼
                                                  cazaofertas-api:3000 (sin puertos)
                                                             │ cuenta de servicio limitada
                                                             ▼
                                                  Firebase Auth + Firestore + FCM
```

La misma API manda los avisos push de las alertas (A-03): cada 30 minutos
compara las alertas activas con `/datos/ofertas.json` y envía por Firebase
Cloud Messaging.

## Seguridad del contenedor

- **Sin puertos publicados.** Docker se salta el firewall de la VM; la API solo
  se alcanza por la red `web`, donde está Caddy. Caddy pone HTTPS (Let's
  Encrypt) y limita el cuerpo a 64 KB.
- **Cuenta de servicio propia, `cazaofertas-api`,** con solo *Firebase
  Authentication Admin*, *Cloud Datastore User* y *Firebase Cloud Messaging
  API Admin* (este último para los avisos push; ya asignado y comprobado con
  un envío `validate_only`). No uses la `firebase-adminsdk` del proyecto: es
  administradora de todo.
- **La llave es un archivo** (`secretos/firebase.json`, permisos 400) montado
  como secreto de Docker y leído con `FIREBASE_SERVICE_ACCOUNT_FILE`. No va en
  variables (se verían con `docker inspect`), en la imagen ni en git.
- **Contenedor encerrado:** usuario sin privilegios (el UID del dueño de la
  llave), sistema de archivos de solo lectura, sin capacidades, sin
  escalamiento, 256 MB de memoria, medio CPU y logs rotados.
- `apps/api/test/despliegue.test.js` falla si alguien publica un puerto, corre
  como root, quita el digest de la imagen o pasa la llave por variable.

## Lo que ya tiene el servidor

Hecho una vez el 2026-12-06:

- Red Docker compartida: `docker network create web`.
- El Caddy del otro proyecto está en la red `web` e importa
  `/home/ubuntu/caddy-sitios/*.caddy`.
- Endurecimiento: paquetes al día, `fail2ban` para SSH, SSH solo con llave y
  solo para `ubuntu`, sin root, y rotación de logs de Docker. La *Security
  List* de Oracle solo abre 22, 80 y 443.

## Primera instalación

Como `ubuntu` en la VM:

```bash
git clone --branch dev https://github.com/DMI-2026/offer-tracker.git ~/offer-tracker
cd ~/offer-tracker/apps/api/despliegue

# 1. Llave (se copia desde tu equipo con scp, nunca por chat ni git)
mkdir -p secretos && chmod 700 secretos
#    scp -i <llave-ssh> cazaofertas-api.json ubuntu@<vm>:~/offer-tracker/apps/api/despliegue/secretos/firebase.json
chmod 400 secretos/firebase.json

# 2. Variables
cp .env.example .env && chmod 600 .env
#    CAZA_UID=$(id -u), CAZA_GID=$(id -g) y FIREBASE_WEB_API_KEY (la de apps/web/js/config.js)

# 3. Ofertas e historial, y su actualización cada 30 min
chmod +x actualizar-ofertas.sh && ./actualizar-ofertas.sh   # datos/ofertas.json y datos/historial.json
sudo cp cazaofertas-ofertas.service cazaofertas-ofertas.timer /etc/systemd/system/
sudo systemctl daemon-reload && sudo systemctl enable --now cazaofertas-ofertas.timer

# 4. API
docker compose up -d --build --wait

# 5. Sitio en Caddy
cp Caddyfile /home/ubuntu/caddy-sitios/cazaofertas.caddy
docker exec lingoflow-caddy caddy reload --config /etc/caddy/Caddyfile
```

## Datos: `ofertas.json` e `historial.json`

`actualizar-ofertas.sh` baja los dos archivos que publica GitHub Pages
(`https://dmi-2026.github.io/offer-tracker/datos/`), revisa su forma (lista
`ofertas` / objeto `series`) y los mueve de forma atómica a `datos/`. El
Compose monta esa carpeta en `/datos` (solo lectura) y le pasa a la API
`OFERTAS_JSON=/datos/ofertas.json` y `HISTORIAL_JSON=/datos/historial.json`;
la API los relee cuando cambia su fecha de modificación.

- Sin `ofertas.json` (o dañado), `GET /api/productos` responde **503
  `SIN_DATOS`**: en producción nunca se sirve el catálogo de ejemplo.
- Sin `historial.json` o sin serie para un producto,
  `GET /api/productos/:id/historial` responde `historial: []` con
  `fuente: "sin-historial"`; nunca inventa puntos.

## Comprobar

```bash
curl -s https://cazaofertas.duckdns.org/api/salud
curl -s 'https://cazaofertas.duckdns.org/api/productos?q=a' | head -c 300       # fuente: promodescuentos
ls -l datos/   # ofertas.json e historial.json, actualizados en los últimos 30 min
# CORS: solo GitHub Pages
curl -sI -H 'Origin: https://dmi-2026.github.io' https://cazaofertas.duckdns.org/api/salud | grep -i access-control
curl -sI -H 'Origin: https://otro.example' https://cazaofertas.duckdns.org/api/salud | grep -ci access-control   # 0
docker compose ps        # cazaofertas-api … (healthy)
systemctl list-timers cazaofertas-ofertas.timer
docker compose logs api | grep '\[avisos\]'   # «activos cada 30 min»
```

## Avisos push de alertas

`docker-compose.yml` ya fija `AVISOS_ALERTAS: "1"` y `ALERTAS_DB: firestore`;
el intervalo sale de `AVISOS_INTERVALO_MIN` en `.env` (opcional, 30 por
defecto, de 5 a 1440). Para apagarlos sin reconstruir, cambia la línea a
`AVISOS_ALERTAS: "0"` y `docker compose up -d`.

Cada corrida deja una línea con conteos, sin datos personales:

```bash
docker compose logs --since 2h api | grep '\[avisos\]'
# [avisos] activos cada 30 min                 (al arrancar)
# [avisos] evaluadas=12 enviadas=1 fallidas=0  (cada corrida)
# [avisos] error al enviar: messaging/...      (código de un envío fallido)
# [avisos] corrida fallida: CONFIG             (sin credencial u ofertas.json)
```

`fallidas` cuenta envíos rechazados; si FCM dice que el token ya no sirve, la
API borra `dispositivos/{uid}` y no lo vuelve a intentar. Si aparece
`[avisos] error al enviar: messaging/mismatched-credential` (FCM respondió
`PERMISSION_DENIED`), revisa que `cazaofertas-api` siga teniendo *Firebase
Cloud Messaging API Admin*. Las reglas de `dispositivos` deben estar publicadas
(`docs/tareas-consola.md`), o la app no puede guardar el token.

## Monitoreo

`.github/workflows/salud-api.yml` revisa `/api/salud` cada 15 minutos desde
GitHub Actions, con tres intentos separados por 30 segundos. Si los tres
fallan, el job queda en rojo y GitHub manda correo a quien hizo el último
cambio a ese archivo (para cambiar quién recibe el aviso, basta con que esa
persona haga un commit al archivo). Solo hace un GET público, sin secretos.
También se puede correr a mano en *Actions → Salud de la API → Run workflow*
(`workflow_dispatch`).

GitHub solo ejecuta los flujos programados (`schedule`) con la versión del
archivo que está en la rama por defecto del repositorio. En
`DMI-2026/offer-tracker` la rama por defecto es `dev` (no `main`; se revisa
en *Settings → General → Default branch* o con
`gh repo view --json defaultBranchRef`), así que el chequeo corre desde que
`salud-api.yml` llegó a `dev`. Si algún día la rama por defecto pasa a ser
`main`, el chequeo y la actualización de ofertas (`ofertas.yml`) solo
correrán cuando esos archivos estén en `main`; mientras tanto se corren a
mano. `ofertas.yml` siempre hace checkout de `dev` y sube los datos a `dev`,
corra desde la rama que corra. Al 2026-12-07 `main` no tiene ningún flujo
en `.github/workflows/`.

Límites: GitHub puede retrasar los jobs programados varios minutos y los
desactiva si el repositorio pasa 60 días sin actividad; en ese caso se
reactiva desde la misma pestaña.

## Actualizar

```bash
cd ~/offer-tracker && git pull --ff-only
cd apps/api/despliegue && docker compose up -d --build --wait
```

Si el cambio agrega un archivo de datos (como `historial.json`), córrelo una
vez a mano antes de reconstruir: `./actualizar-ofertas.sh`. El timer lo
mantiene después.

Si el nuevo contenedor no queda sano, `git checkout <commit anterior>` y repite
`docker compose up -d --build --wait`.

## Cambiar la llave

1. Google Cloud → IAM → Cuentas de servicio → `cazaofertas-api` → Claves →
   crear una nueva (JSON).
2. Reemplaza `secretos/firebase.json` (permisos 400) y
   `docker compose up -d --force-recreate`.
3. Borra la clave anterior en la consola.

Si la llave se filtra, bórrala en la consola **primero**; la API deja de
funcionar hasta que pongas la nueva.
