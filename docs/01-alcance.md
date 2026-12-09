# SOW · Alcance (docs/01-alcance.md)

## Objetivo

Que una persona que quiere comprar un producto encuentre en segundos en qué tienda está más barato hoy y reciba un aviso cuando el precio baje, desde su celular.

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué | Fecha |
| --- | --- | --- | --- | --- |
| D-01 | Metodología ágil: Scrum con sprints de una semana y revisión los viernes | Cascada con entregas por mes | El curso tiene semanas de 5 días y necesitamos retroalimentación del profesor cada semana | 2026-11-11 |
| D-02 | App móvil en Flutter (un solo código para Android y web). La web se hizo aparte en HTML, CSS y JavaScript sin compilación (`apps/web`) y Firebase solo está configurado para Android en la app (2026-12-07) | App nativa Android con Kotlin | El equipo ya trabajó Flutter en las semanas 4 a 7 y no hay tiempo para aprender dos stacks | 2026-11-11 |
| D-03 | Backend propio en Node.js + Express | Firebase puro (sin servidor) | La comparación de precios y las alertas necesitan lógica programada y un cron; Firestore solo no alcanza | 2026-11-11 |
| D-04 | Precios desde la API pública de un agregador de tiendas, con respaldo de scraping manual autorizado | Scraping directo de cada tienda | El scraping directo se bloquea con facilidad y es frágil; preferimos una fuente con contrato | 2026-11-11 |
| D-05 | Notificaciones push con Firebase Cloud Messaging. Desde 2026-12-07 las envía la API cada 30 minutos (A-03) a la app Android | Correo electrónico | El aviso sirve solo si llega al momento y al celular | 2026-11-11 |
| D-06 | Autenticación con Firebase Auth (correo y Google). Google no se implementó: solo correo y contraseña (2026-12-07) | Usuarios y contraseñas propios | No queremos guardar contraseñas; Auth ya resuelve hash, recuperación y verificación | 2026-11-11 |
| D-07 | Pagos y compra dentro de la app quedan fuera de la v1 | Carrito con pago integrado | Manejo de dinero y datos de tarjeta: riesgo alto sin tiempo para probarlo | 2026-11-11 |
| D-08 | Base de datos PostgreSQL en el servicio en la nube (reemplazada en v1 por D-10) | SQLite en el servidor | SQLite no aguanta dos procesos ni respaldos automáticos en la nube | 2026-11-11 |
| D-09 | Fuente actual: RSS público de Promodescuentos con atribución visible, sin alojar imágenes; para producción se pedirá autorización o se usará API/afiliados oficiales | Scraping directo de tiendas o republicar sin permiso | El RSS es estable y permite demo; sus términos prohíben reproducir sin autorización | 2026-12-04 |
| D-10 | Unificar la persistencia en la nube de v1 en Cloud Firestore (`offer-tracker-10c`) (Storage retirado por D-13; la foto del reporte también va en Firestore desde D-17) | Operar PostgreSQL/Supabase separado junto a Firebase | Evita dividir cuentas, reglas y cuotas entre dos proveedores; Firestore cubre perfiles, ofertas, reportes, alertas y favoritos con reglas por `uid` (actualiza D-08 para v1) | 2026-12-05 |
| D-11 | La API corre en Docker en una VM de Oracle Cloud (Always Free, ARM64) detrás del Caddy compartido con otro proyecto, en `cazaofertas.duckdns.org`; la web sigue en GitHub Pages | Render/Railway gratis o Cloud Functions (plan Blaze) | El servidor ya existe sin costo y con HTTPS; los planes gratis de PaaS se duermen y Blaze pide tarjeta. Se compensa el servidor compartido con una cuenta de servicio limitada, llave como archivo y contenedor sin puertos ni privilegios (`docs/despliegue-oracle.md`) | 2026-12-06 |
| D-12 | Los correos de cuenta usan el texto, el remitente y la página genéricos de Firebase (en español) mientras Firebase bloquee editar las plantillas del proyecto | Que la API mande sus propios correos con un proveedor (Brevo, Resend o Gmail) y enlace a `accion.html` | Firebase bloquea las plantillas en este proyecto (API y consola, aviso antiphishing). La *Password policy* ya protege la página genérica; un proveedor pediría otra cuenta, otra llave en el servidor y más código solo por el diseño. `accion.html` queda lista por si se desbloquea (`docs/correos-firebase.md`) | 2026-12-06 |
| D-13 | **Reemplazada por D-17.** La foto del reporte se guarda solo en el teléfono; la app no usa Firebase Storage | Pasar al plan Blaze para crear el bucket de Storage; subir la foto al servidor de Oracle (D-11) | El proyecto `offer-tracker-10c` no tiene bucket y crear uno nuevo exige facturación, y un reporte con foto fallaba por completo; subirla a la API sumaría superficie de ataque (cargas de archivos, disco y acceso por dueño en un servidor compartido). La foto es opcional y sirve como evidencia para quien reporta: se copia al directorio privado de la app (`fotos_reportes/{uid}/{id}.jpg`), nunca sale del teléfono y se borra con el reporte o al desinstalar. El documento `reportes/{id}` ya no lleva `foto_url` (las reglas lo rechazan); se quitaron `firebase_storage` y `storage.rules` | 2026-12-07 |
| D-14 | La web publicada muestra solo las ofertas reales de `datos/ofertas.json` (cada una de una sola tienda): mientras cargan dice «Cargando ofertas…» y si fallan muestra el error con «Reintentar». El catálogo de ejemplo de `js/datos.js` queda solo para pruebas y la portada ya no consulta `/api/productos` (#109) | Mostrar el catálogo de ejemplo mientras carga o si falla; respaldo en `/api/productos` | El catálogo de ejemplo (8 productos inventados) se veía y se podía guardar como si fueran ofertas reales. `ofertas.json` se publica junto a la web, así que si la página cargó lo normal es que el JSON también; la API devolvería el mismo feed u ofertas de ejemplo | 2026-12-07 |
| D-15 | El aviso de una alerta llega cuando alguna oferta del día cuyo título contiene todas las palabras de la búsqueda está al precio objetivo o menos; se revisa cada 30 minutos, así que puede tardar hasta unos 60 minutos desde que la oferta aparece en el feed (30 del timer de `ofertas.json` + 30 de la revisión). Un aviso por alerta cada 12 horas como máximo y nunca dos por la misma oferta si no bajó más. Solo en Android (la app no tiene configuración de iOS) y con el permiso de notificaciones concedido. Cambia el criterio 3 (antes «menos de 5 minutos») | Revisar cada minuto o comparar contra un catálogo con historial por producto | El feed solo se actualiza cada 30 minutos: revisar más seguido no adelanta nada y gasta cuota de Firestore. El feed no tiene un identificador de producto, así que la búsqueda por palabras es lo que la app ya usa para buscar | 2026-12-07 |
| D-16 | Se quita «Ordenar por cercanía» de la ficha de oferta; la ubicación (P2) solo se usa para la zona de un reporte | Mantenerlo con coordenadas de ejemplo y la aclaración «las ubicaciones son de ejemplo»; conseguir un catálogo de sucursales | Las coordenadas eran inventadas (seis tiendas fijas en Morelia, varias solo venden en línea): el orden no significaba nada y no hay una fuente de sucursales reales | 2026-12-07 |
| D-17 | La foto del reporte se guarda en Firestore (`fotos/{reporteId}`, base64 reducido, solo su dueño); no se usa Firebase Storage. Reemplaza a D-13 | Firebase Storage (exige el plan Blaze con tarjeta); el servidor de Oracle (D-11), con más superficie de ataque (cargas de archivos, disco y acceso por dueño en un servidor compartido); dejarla solo en el teléfono (no cumple la rúbrica P1: guardar la foto en la nube con acceso restringido al dueño) | La rúbrica de P1 pide capturar o elegir una foto ligada a un registro, reducirla antes de subirla y guardarla en la nube con acceso restringido al dueño, y S4 pide reglas del almacenamiento en la nube probadas. Storage no es posible (el proyecto no tiene bucket y crearlo exige Blaze). La app reduce la foto (JPEG, 1024 px de ancho, calidad 60, como máximo 300 000 bytes) y la sube como base64 a `fotos/{reporteId}` (id del documento = id del reporte `{uid}_N`, N de 0 a 99) con exactamente `uid`, `datos`, `tipo` (`image/jpeg`) y `creado`; el reporte lleva `con_foto` (opcional, bool). Las reglas dejan leer, reemplazar y borrar solo al dueño, exigen correo verificado y que el reporte exista y sea suyo, y limitan `datos` a 450 000 caracteres (13 pruebas nuevas en el emulador). Se conserva una copia en el teléfono como caché para «Ver foto» sin red y se borra todo con el reporte. Las fotos de reportes anteriores (solo en el teléfono) se ofrecen al editar y no se migran solas | 2026-12-09 |
| D-18 | Las ofertas reales salen de **20 feeds RSS** de Promodescuentos (`todas`, `nuevas`, `hot` y 17 categorías `grupo/*`), sin repetidos por clave, de la más nueva a la más vieja, con un máximo de 14 días de antigüedad y 600 ofertas; los feeds se piden de uno en uno con 1.5 s de pausa y uno que falle no tira a los demás | Seguir con solo `rss/todas`; API de Mercado Libre (exige app registrada y token, responde 403 sin ellos); scraping de tiendas (viola sus términos y se rompe); paginar con `?page=` | Cada feed entrega solo 30 ofertas y `?page=` devuelve las mismas, así que con `todas` quedaban 25 ofertas útiles. Los 20 feeds suman unas 390 ofertas con precio (medido el 2026-12-09). Son rutas `/rss/` que el `robots.txt` permite; 20 peticiones cada 30 minutos es poco tráfico, pero D-09 (autorización de Promodescuentos) sigue pendiente para producción. El historial de precios descarta las series sin movimiento por más de 30 días para no crecer sin fin | 2026-12-09 |
| D-19 | El APK entrega la interfaz **amarilla de la web** (`CazaApp`, `apps/mobile/lib/web/`, la misma de GitHub Pages) y no la verde nativa; para cumplir la rúbrica, esa interfaz usa los servicios ya probados de `lib/capacidades/`, `lib/reportes/`, `lib/notificaciones/` y `lib/busqueda/`: foto reducida y subida a `fotos/{id}` (P1, D-17), ubicación con zona manual (P2), recordatorio local con interruptor y avisos push (P3), huella biométrica (O1), lector de códigos con permiso explicado (O2), WhatsApp (O7), compartir (O10) y búsqueda por voz; más «Mis reportes» (ver, editar y borrar) | Entregar la interfaz verde nativa (cumplía todo, pero el equipo y la demo esperan el diseño de la web); entregar la interfaz de la web como estaba (le faltaban foto en la nube, biometría, WhatsApp, voz y el CRUD de reportes) | El equipo muestra la web como producto y el APK debe verse igual. La interfaz nativa sigue en `lib/` como respaldo probado y sus servicios se comparten, así que las pruebas de capacidades valen para las dos | 2026-12-09 |

## Módulos y fases

- **Fase 1 — Buscar y comparar.** La persona busca un producto, ve las ofertas ordenadas por precio y abre el enlace de la tienda.
- **Fase 2 — Historial y alertas.** La persona ve la gráfica de precios de las últimas semanas y registra una alerta de bajada.
- **Fase 3 — Cuenta y favoritos.** La persona inicia sesión, guarda productos favoritos y revisa sus alertas activas.
- **Fase 4 — Administración.** El equipo carga productos y revisa que las fuentes de precios respondan.

## Plan temporal

| Fecha | Hito | Responsable |
| --- | --- | --- |
| 2026-11-11 | Monorepo, documentos y AGENTS.md entregados | Sergio Jhoel Garduño Cruz |
| 2026-11-18 | Flutter con pantalla de búsqueda conectada a datos de prueba | PanAdir |
| 2026-11-25 | API de búsqueda e historial desplegada | Sergio Jhoel Garduño Cruz |
| 2026-12-02 | Historial de precios y alertas funcionando | Sergio Jhoel Garduño Cruz |
| 2026-12-09 | Cuenta, favoritos y pruebas de las tres capas | José Eduardo Casarrubias Aleman |
| 2026-12-15 | Defensa y entrega final de la unidad | José Eduardo Casarrubias Aleman |

## Riesgos

| # | Riesgo | Mitigación | Responsable |
| --- | --- | --- | --- |
| R-01 | La fuente de precios bloquea o cambia su API | Plan original: caché de 6 horas. Lo real (2026-12-07): el cron baja el RSS cada 30 minutos y, si falla, quedan publicados los últimos `ofertas.json` e `historial.json`, que el servidor descarga cada 30 minutos y la API relee por fecha de modificación (I-03). Cada oferta muestra hace cuánto se actualizó. Un fallo del cron deja el flujo en rojo en GitHub Actions; no hay aviso automático tras 3 fallos | Sergio Jhoel Garduño Cruz |
| R-02 | Un precio guardado ya no es el real al abrir la tienda | La ficha muestra la hora de actualización y el enlace va a la tienda oficial | PanAdir |
| R-03 | FCM no entrega la notificación | La alerta se guarda igual en la base y se muestra en la lista al abrir la app | José Eduardo Casarrubias Aleman |
| R-04 | Se filtra una llave de servicio en el repositorio | .gitignore desde el primer commit y revisión del PR antes de fusionar | José Eduardo Casarrubias Aleman |

## Criterios de aceptación de alto nivel

1. Una búsqueda devuelve al menos 3 ofertas de tiendas distintas en menos de 2 segundos.
2. Cada oferta muestra tienda, precio, moneda y hora de actualización.
3. Un usuario con sesión y avisos activos en la app Android (iOS no está configurado; la web solo avisa con la página abierta) crea una alerta y recibe el aviso push a más tardar en la siguiente revisión (cada 30 minutos) después de que una oferta del día llegue a su precio objetivo (D-15).
4. Toda pantalla de la app funciona sin conexión mostrando los últimos datos guardados.
5. Con 50 usuarios simultáneos la búsqueda sigue respondiendo en menos de 3 segundos.

## Fuera de alcance

- Pagos o compras dentro de la app (D-07).
- Versión de escritorio.
- Programa de lealtad, cupones y códigos de descuento.
- Comparación de envíos y tiempos de entrega por tienda.

## Documentos del proyecto

| Documento | ¿Lo necesitamos? | Por qué |
| --- | --- | --- |
| SOW (01-alcance) | Sí, obligatorio | Define qué se construye y en qué orden |
| PRD (02-prd) | Sí, obligatorio | Traduce el alcance en historias y criterios |
| INTEGRACIONES (03) | Sí | Usamos 3 servicios externos: fuente de precios, Firebase Auth y FCM |
| ARQUITECTURA (04) | Sí | Describe la relación entre app móvil, web, API Express y servicios de Firebase |
| MODELO DE DATOS (05) | Sí | Guardamos entidades relacionadas: usuario, editor, oferta/producto, tienda, precio, reporte, favorito y alerta |
| CONVENCIONES (06) | Sí, obligatorio | El equipo necesita reglas comunes de ramas, código y pruebas |
