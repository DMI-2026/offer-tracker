# ARQUITECTURA (docs/04-arquitectura.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| A-01 | La app habla con una sola API propia | La app leyendo la base de datos | Las reglas de negocio y la llave de precios viven en un solo lugar |
| A-02 | Un solo backend monolítico con módulos | Microservicios separados | Un equipo de cuatro personas no sostiene varios despliegues |
| A-03 | Cada 30 minutos la API en el servidor (D-11) evalúa las alertas activas de Firestore contra las ofertas del día (`ofertas.json`, que el timer del servidor descarga cada 30 min) y manda el aviso por FCM (`src/servicios/avisosServicio.js`, `AVISOS_ALERTAS=1`). Antes estaba pendiente (2026-12-07) | Actualizar solo cuando el usuario abre la app; o Cloud Functions (plan Blaze) | Las alertas deben dispararse aunque nadie esté usando la app. La API ya corre siempre, tiene la cuenta de servicio y lee el mismo `ofertas.json` que la búsqueda |
| A-04 | Capas explícitas: dominio (reglas puras) → aplicación (servicios) → infraestructura (proveedores/persistencia) → http (rutas y DTO) | Lógica mezclada en rutas y widgets | La validación se prueba sin red y las rutas solo orquestan |
| A-05 | Arquitectura híbrida en v1: Flutter consume Express para comparar precios y usa Firebase Auth/Firestore con reglas por `uid` (sin Storage, D-13; la foto del reporte va en Firestore, D-17); Express guarda sus alertas en Firestore mediante `src/db/` con el mismo documento que la app (M-07; actualiza A-01 para v1) | Forzar todo el CRUD móvil por Express o levantar PostgreSQL aparte | Evita operar dos bases en la nube, garantiza aislamiento con reglas verificadas en emulador y mantiene la caché/fuente de precios en el backend (D-10) |
| A-06 | El cron de GitHub Actions solo regenera `ofertas.json` e `historial.json` en el repositorio y vuelve a publicar la web; no escribe en Firestore ni evalúa alertas: eso lo hace la API en el servidor (A-03, desde 2026-12-07) | Evaluar alertas desde el mismo cron | Necesitaría la cuenta de servicio en los secretos del repositorio; en el servidor ya está como archivo de solo lectura |

## Cómo se compone

```mermaid
flowchart LR
  RSS["RSS de Promodescuentos"] --> F["Cron GitHub Actions (30 min)"]
  F --> J[("ofertas.json / historial.json en GitHub Pages")]
  W["App Web (PWA)"] --> J
  W -->|"/api/auth/*"| B["API Node + Express (Oracle, D-11)"]
  W -->|"renovar token"| E["Firebase Auth"]
  T["Timer del servidor (30 min)"] -->|descarga| K[("/datos/ofertas.json e historial.json")]
  J -.-> T
  A["App Flutter (Android)"] -->|"descarga ofertas.json / historial.json"| J
  A -->|"/api/productos (pantallas nativas)"| B
  A --> E
  A --> C[("Cloud Firestore")]
  B -->|"lee por mtime"| K
  B --> E
  B -->|"alertas, perfiles, dispositivos, avisos"| C
  B -->|"avisos de alertas (30 min)"| G["Firebase Cloud Messaging"]
  G -->|aviso push| A
```

- **App Flutter (`apps/mobile`):** el APK abre la interfaz amarilla de `lib/web` (D-19), que al iniciar muestra el respaldo empaquetado en `assets/datos/` y enseguida descarga `ofertas.json` e `historial.json` publicados en GitHub Pages (si falla la descarga conserva el respaldo); las pantallas nativas verdes de `lib/` siguen en el código y consultan `/api/productos`. Pantallas de inicio, búsqueda con caché offline, ficha (la gráfica de historial solo aparece con datos reales; hoy la app no los recibe), favoritos, alertas, cuenta y reportes con capacidades del dispositivo.
- **App Web (`apps/web`):** PWA que muestra las ofertas e historial de `datos/ofertas.json` y `datos/historial.json` publicados con la web (no consulta `/api/productos`, D-14). La sesión pasa por el puente `/api/auth/*` de la API (D-11); solo la renovación del token va directo a Firebase Auth. Guardados y alertas viven en `localStorage` y las alertas solo se revisan con la página abierta.
- **API Express (`apps/api`):** busca en el `ofertas.json` que el timer del servidor descarga de GitHub Pages (`OFERTAS_JSON`; no consulta el RSS) y sirve el historial real de `historial.json` (`HISTORIAL_JSON`); los relee cuando cambia su fecha de modificación. Verifica tokens con Firebase Admin, aplica rate limit y guarda alertas en Firestore con `src/db/alertasRepositorio.js` (`ALERTAS_DB=firestore`); sin esa variable usa memoria o el archivo de `ALERTAS_JSON`, solo para desarrollo. Responde 201 cuando Firestore confirmó la escritura. Con la misma variable, el puente `/api/auth` crea el perfil `usuarios/{uid}` de quien se registra o entra desde la web si falta (`src/db/perfilesRepositorio.js`, M-08); si falla, el acceso sigue y solo se registra el código del error.
- **Cloud Firestore (`offer-tracker-10c`):** almacena perfiles (`usuarios`), roles (`editores`), catálogo compartido (`ofertas`), reportes (`reportes`, con el indicador `con_foto`), fotos de reportes (`fotos/{reporteId}`: JPEG reducido en base64, solo su dueño, D-17; la app también conserva una copia local como caché, `fotos_reportes/{uid}/{id}.jpg`), alertas (`alertas`), favoritos (`favoritos`), tokens de dispositivo (`dispositivos/{uid}`) y último aviso por alerta (`avisos/{alertaId}`, solo la API).
- **Firebase Auth:** emite y valida la identidad del usuario en móvil, web y backend.
- **Cron de precios:** actualiza cada 30 minutos `ofertas.json` y acumula un punto diario real en `historial.json`. No escribe en Firestore ni evalúa alertas (A-06).
- **Avisos de alertas (A-03):** con `AVISOS_ALERTAS=1` y `ALERTAS_DB=firestore`, la API corre `evaluarAlertas` un minuto después de arrancar y luego cada `AVISOS_INTERVALO_MIN` minutos (30), sin solapar corridas. Lee hasta 500 alertas con `activa == true`; una alerta coincide con una oferta del día si todas las palabras de su término (sin acentos ni mayúsculas, de dos letras o más) aparecen como palabras del título (también en plural), la oferta está en MXN y su precio es igual o menor al objetivo. Avisa por la más barata al token de `dispositivos/{uid}` (si no hay, no envía) y guarda `avisos/{alertaId}` para no repetir: no vuelve a avisar de la misma oferta si no bajó más, ni más de una vez cada 12 horas por alerta. Hasta 200 envíos por corrida. La alerta sigue activa.
- **Notificaciones:** recordatorio diario local en el dispositivo (P3) y avisos push de precio por FCM (canal Android `avisos_precio`). Con la app abierta, la app muestra el aviso con una notificación local; en segundo plano lo muestra el sistema, y al tocarlo la app abre la pestaña Alertas.

## Cómo escala

- Primer cuello de botella: la fuente de precios. Ni la web ni la API llaman al RSS por cada búsqueda: el cron lo baja una vez cada 30 minutos y todos leen el `ofertas.json` resultante (I-03, actualizada).
- La API devuelve como máximo 10 ofertas por búsqueda y la web pinta de 12 en 12; no se agrega otra caché hasta superar 500 usuarios al día.
- No se optimiza la gráfica de historial hasta que haya más de 10 000 precios guardados.

## Cómo se aísla

- Autenticación: Firebase Auth emite el token; la API lo verifica en cada petición protegida.
- Autorización: cada usuario solo lee y escribe sus favoritos y alertas; la API filtra por el identificador del token y nunca por un parámetro del cliente.
- Secretos: la cuenta de servicio de Firebase (`cazaofertas-api`) es un archivo de solo lectura montado como secreto de Docker y leído con `FIREBASE_SERVICE_ACCOUNT_FILE` (D-11); nunca va en variables, en la imagen ni en git. Las demás variables viven en el `.env` del servidor (I-01).
- Datos personales: solo correo, nombre, ubicación aproximada del reporte y token de dispositivo (`dispositivos/{uid}`, que se borra al cerrar sesión o apagar los avisos). La persona borra sus reportes, alertas y favoritos desde la app; la app no tiene un botón para borrar la cuenta y el perfil no se borra desde el cliente (M-04).
