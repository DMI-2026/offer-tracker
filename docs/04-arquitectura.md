# ARQUITECTURA (docs/04-arquitectura.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| A-01 | La app habla con una sola API propia | La app leyendo la base de datos | Las reglas de negocio y la llave de precios viven en un solo lugar |
| A-02 | Un solo backend monolítico con módulos | Microservicios separados | Un equipo de cuatro personas no sostiene varios despliegues |
| A-03 | Cada 30 minutos la API en el servidor (D-11) evalúa las alertas activas de Firestore contra las ofertas del día (`ofertas.json`, que el timer del servidor descarga cada 30 min) y manda el aviso por FCM (`src/servicios/avisosServicio.js`, `AVISOS_ALERTAS=1`). Antes estaba pendiente (2026-12-07) | Actualizar solo cuando el usuario abre la app; o Cloud Functions (plan Blaze) | Las alertas deben dispararse aunque nadie esté usando la app. La API ya corre siempre, tiene la cuenta de servicio y lee el mismo `ofertas.json` que la búsqueda |
| A-04 | Capas explícitas: dominio (reglas puras) → aplicación (servicios) → infraestructura (proveedores/persistencia) → http (rutas y DTO) | Lógica mezclada en rutas y widgets | La validación se prueba sin red y las rutas solo orquestan |
| A-05 | Arquitectura híbrida en v1: Flutter consume Express para comparar precios y usa Firebase Auth/Firestore con reglas por `uid` (sin Storage, D-13); Express guarda sus alertas en Firestore mediante `src/db/` con el mismo documento que la app (M-07; actualiza A-01 para v1) | Forzar todo el CRUD móvil por Express o levantar PostgreSQL aparte | Evita operar dos bases en la nube, garantiza aislamiento con reglas verificadas en emulador y mantiene la caché/fuente de precios en el backend (D-10) |
| A-06 | El cron de GitHub Actions solo regenera `ofertas.json` e `historial.json` en el repositorio y vuelve a publicar la web; no escribe en Firestore ni evalúa alertas: eso lo hace la API en el servidor (A-03, desde 2026-12-07) | Evaluar alertas desde el mismo cron | Necesitaría la cuenta de servicio en los secretos del repositorio; en el servidor ya está como archivo de solo lectura |

## Cómo se compone

```mermaid
flowchart LR
  A["App Flutter"] --> B["API Node + Express"]
  A --> E["Firebase Auth"]
  A --> C[("Cloud Firestore")]
  W["App Web (PWA)"] --> B
  W --> E
  W --> J[("ofertas.json / historial.json")]
  B --> C
  B --> D["Fuente de precios (RSS / API)"]
  B --> E
  F["Cron GitHub Actions (30 min)"] --> J
  T["Timer del servidor (30 min)"] -->|descarga| K[("ofertas.json en el servidor")]
  J -.-> T
  B -->|"avisos de alertas (30 min)"| K
  B -->|"lee alertas y dispositivos"| C
  B --> G["Firebase Cloud Messaging"]
  G -->|aviso push| A
```

- **App Flutter (`apps/mobile`):** pantallas de inicio, búsqueda con caché offline, ficha (la gráfica de historial solo aparece con datos reales; hoy la app no los recibe), favoritos, alertas, cuenta y reportes con capacidades del dispositivo.
- **App Web (`apps/web`):** PWA que consume el catálogo/historial del feed (o la API Express si se configura), autentica con Firebase Auth y guarda preferencias locales en `localStorage`.
- **API Express (`apps/api`):** verifica tokens con Firebase Admin, aplica rate limit/caché sobre la fuente de precios y guarda alertas en Firestore con `src/db/alertasRepositorio.js` (`ALERTAS_DB=firestore`); sin esa variable usa memoria o el archivo de `ALERTAS_JSON`, solo para desarrollo. Responde 201 cuando Firestore confirmó la escritura. Con la misma variable, el puente `/api/auth` crea el perfil `usuarios/{uid}` de quien se registra o entra desde la web si falta (`src/db/perfilesRepositorio.js`, M-08); si falla, el acceso sigue y solo se registra el código del error.
- **Cloud Firestore (`offer-tracker-10c`):** almacena perfiles (`usuarios`), roles (`editores`), catálogo compartido (`ofertas`), reportes (`reportes`, sin foto: la foto opcional se queda en el teléfono, D-13), alertas (`alertas`), favoritos (`favoritos`), tokens de dispositivo (`dispositivos/{uid}`) y último aviso por alerta (`avisos/{alertaId}`, solo la API).
- **Firebase Auth:** emite y valida la identidad del usuario en móvil, web y backend.
- **Cron de precios:** actualiza cada 30 minutos `ofertas.json` y acumula un punto diario real en `historial.json`. No escribe en Firestore ni evalúa alertas (A-06).
- **Avisos de alertas (A-03):** con `AVISOS_ALERTAS=1` y `ALERTAS_DB=firestore`, la API corre `evaluarAlertas` un minuto después de arrancar y luego cada `AVISOS_INTERVALO_MIN` minutos (30), sin solapar corridas. Lee hasta 500 alertas con `activa == true`; una alerta coincide con una oferta del día si todas las palabras de su término (sin acentos ni mayúsculas, de dos letras o más) aparecen como palabras del título (también en plural), la oferta está en MXN y su precio es igual o menor al objetivo. Avisa por la más barata al token de `dispositivos/{uid}` (si no hay, no envía) y guarda `avisos/{alertaId}` para no repetir: no vuelve a avisar de la misma oferta si no bajó más, ni más de una vez cada 12 horas por alerta. Hasta 200 envíos por corrida. La alerta sigue activa.
- **Notificaciones:** recordatorio diario local en el dispositivo (P3) y avisos push de precio por FCM (canal Android `avisos_precio`). Con la app abierta, la app muestra el aviso con una notificación local; en segundo plano lo muestra el sistema, y al tocarlo la app abre la pestaña Alertas.

## Cómo escala

- Primer cuello de botella: la llamada a la fuente de precios. Se resuelve con la caché de 6 horas (I-03) y procesando productos en lotes.
- La búsqueda se pagina; no se agrega caché en memoria hasta superar 500 usuarios al día.
- No se optimiza la gráfica de historial hasta que haya más de 10 000 precios guardados.

## Cómo se aísla

- Autenticación: Firebase Auth emite el token; la API lo verifica en cada petición protegida.
- Autorización: cada usuario solo lee y escribe sus favoritos y alertas; la API filtra por el identificador del token y nunca por un parámetro del cliente.
- Secretos: llaves de la fuente de precios y de administrador de Firebase solo en variables de entorno del servidor (I-01).
- Datos personales: solo correo, nombre y token de dispositivo; se eliminan al borrar la cuenta.
