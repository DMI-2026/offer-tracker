# ARQUITECTURA (docs/04-arquitectura.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| A-01 | La app habla con una sola API propia | La app leyendo la base de datos | Las reglas de negocio y la llave de precios viven en un solo lugar |
| A-02 | Un solo backend monolítico con módulos | Microservicios separados | Un equipo de cuatro personas no sostiene varios despliegues |
| A-03 | (Pendiente; en v1 aplica A-06) Un trabajo programado (cron) cada 30 minutos actualiza precios y evalúa alertas | Actualizar solo cuando el usuario abre la app | Las alertas deben dispararse aunque nadie esté usando la app |
| A-04 | Capas explícitas: dominio (reglas puras) → aplicación (servicios) → infraestructura (proveedores/persistencia) → http (rutas y DTO) | Lógica mezclada en rutas y widgets | La validación se prueba sin red y las rutas solo orquestan |
| A-05 | Arquitectura híbrida en v1: Flutter consume Express para comparar precios y usa Firebase Auth/Firestore con reglas por `uid` (sin Storage, D-13); Express guarda sus alertas en Firestore mediante `src/db/` con el mismo documento que la app (M-07; actualiza A-01 para v1) | Forzar todo el CRUD móvil por Express o levantar PostgreSQL aparte | Evita operar dos bases en la nube, garantiza aislamiento con reglas verificadas en emulador y mantiene la caché/fuente de precios en el backend (D-10) |
| A-06 | En v1 el cron de GitHub Actions solo regenera `ofertas.json` e `historial.json` en el repositorio y vuelve a publicar la web; no escribe en Firestore ni evalúa alertas | Evaluar alertas desde el mismo cron | Necesitaría una cuenta de servicio en los secretos del repositorio y un canal push real (FCM); mientras tanto las alertas se guardan pero nadie las dispara |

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
```

- **App Flutter (`apps/mobile`):** pantallas de inicio, búsqueda con caché offline, ficha (la gráfica de historial solo aparece con datos reales; hoy la app no los recibe), favoritos, alertas, cuenta y reportes con capacidades del dispositivo.
- **App Web (`apps/web`):** PWA que consume el catálogo/historial del feed (o la API Express si se configura), autentica con Firebase Auth y guarda preferencias locales en `localStorage`.
- **API Express (`apps/api`):** verifica tokens con Firebase Admin, aplica rate limit/caché sobre la fuente de precios y guarda alertas en Firestore con `src/db/alertasRepositorio.js` (`ALERTAS_DB=firestore`); sin esa variable usa memoria o el archivo de `ALERTAS_JSON`, solo para desarrollo. Responde 201 cuando Firestore confirmó la escritura. Con la misma variable, el puente `/api/auth` crea el perfil `usuarios/{uid}` de quien se registra o entra desde la web si falta (`src/db/perfilesRepositorio.js`, M-08); si falla, el acceso sigue y solo se registra el código del error.
- **Cloud Firestore (`offer-tracker-10c`):** almacena perfiles (`usuarios`), roles (`editores`), catálogo compartido (`ofertas`), reportes (`reportes`, sin foto: la foto opcional se queda en el teléfono, D-13), alertas (`alertas`) y favoritos (`favoritos`).
- **Firebase Auth:** emite y valida la identidad del usuario en móvil, web y backend.
- **Cron de precios:** actualiza cada 30 minutos `ofertas.json` y acumula un punto diario real en `historial.json`. No escribe en Firestore ni evalúa alertas (A-06).
- **Notificaciones:** recordatorios locales activos en el dispositivo (P3) y canal push FCM documentado para eventos remotos.

## Cómo escala

- Primer cuello de botella: la llamada a la fuente de precios. Se resuelve con la caché de 6 horas (I-03) y procesando productos en lotes.
- La búsqueda se pagina; no se agrega caché en memoria hasta superar 500 usuarios al día.
- No se optimiza la gráfica de historial hasta que haya más de 10 000 precios guardados.

## Cómo se aísla

- Autenticación: Firebase Auth emite el token; la API lo verifica en cada petición protegida.
- Autorización: cada usuario solo lee y escribe sus favoritos y alertas; la API filtra por el identificador del token y nunca por un parámetro del cliente.
- Secretos: llaves de la fuente de precios y de administrador de Firebase solo en variables de entorno del servidor (I-01).
- Datos personales: solo correo, nombre y token de dispositivo; se eliminan al borrar la cuenta.
