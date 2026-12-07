# MODELO DE DATOS (docs/05-datos.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| M-01 | El precio se guarda en centavos enteros | Número decimal | Evita errores de redondeo en las comparaciones |
| M-02 | Cada precio es una fila nueva con su fecha | Un solo precio que se sobrescribe | Sin historial no hay gráfica ni alertas |
| M-03 | Las alertas se marcan como atendidas, no se borran | Borrarlas al disparar | El usuario puede revisar cuándo se le avisó |
| M-04 | Las ofertas y perfiles en Firestore nunca se eliminan desde la app | Permitir borrado al cliente | Conserva evidencia y evita pérdidas accidentales durante el proyecto |
| M-05 | El rol editor existe como documento `editores/{uid}` con `activo == true` | Campo editable dentro del perfil | Una persona no puede asignarse permisos a sí misma |
| M-06 | `reportes`, `alertas` y `favoritos` guardan el `uid` inmutable del dueño y permiten CRUD completo solo a ese `uid` | Registros compartidos sin dueño o sin opción de baja | Cumple mínimo privilegio (S4) y permite al usuario eliminar sus propios datos (D-10) |
| M-07 | La API guarda las alertas en `alertas/{id}` con el mismo documento que la app (`uid`, `termino`, `objetivo_centavos`, `activa`, `creado`) y solo en MXN | Agregar a ese documento los campos de la API (`usuarioId`, `moneda`, `estado`…) | Las reglas usan `hasOnly`: con campos extra la app ya no podría pausar ni editar la alerta. El documento no guarda moneda, así que la API rechaza otra distinta de MXN (#67) |
| M-08 | La API crea `usuarios/{uid}` con el mismo documento que la app (`correo` 3–254, `nombre` ≤60, sin otras claves) al registrarse desde la web y, si falta, al iniciar sesión; usa `create` y nunca pisa un perfil existente. Si Firestore falla, el registro o el login responden igual y solo se registra el código del error (2026-12-07, #103) | Que el registro falle (o borre la cuenta, como la app) si el perfil no se guarda; o escribir con `set` en cada login | La cuenta ya existe en Firebase Auth: con un error la persona reintentaría y chocaría con `EMAIL_EXISTS`. El siguiente login completa el perfil, también el de las cuentas web creadas antes. `set` borraría el nombre que la persona cambió en la app |
| M-09 | El id de una oferta del feed es estable: `po-{clave}` en `ofertas.json` y `real-{clave}` en la web, con la `clave` de Promodescuentos (la misma de `historial.json`). Al abrir la web, los guardados y alertas de `localStorage` con el id viejo `real-rN-clave` se migran y los del catálogo de ejemplo se descartan (2026-12-07, #109) | Seguir con `rN-clave` (N = posición en el feed) | La posición cambia en cada actualización: guardados y alertas no encontraban la oferta y se quedaban con el precio congelado, así que una alerta nunca detectaba una baja real |

## ERD conceptual

```mermaid
erDiagram
  USUARIO ||--o{ ALERTA : crea
  USUARIO ||--o{ FAVORITO : guarda
  USUARIO ||--o{ REPORTE : publica
  PRODUCTO ||--o{ PRECIO : tiene
  TIENDA ||--o{ PRECIO : publica
  PRODUCTO ||--o{ ALERTA : vigila
  PRODUCTO ||--o{ FAVORITO : recibe
  USUARIO ||--o| EDITOR : puede_tener
  EDITOR ||--o{ OFERTA : publica
```

## Diccionario breve

| Entidad | Dónde vive (v1) | Qué representa | Quién la crea | Quién la lee |
| --- | --- | --- | --- | --- |
| USUARIO | Firebase Auth + `usuarios/{uid}` | Persona con sesión iniciada (correo y nombre) | Firebase Auth; el perfil, la app al registrarse o la API al registrarse o iniciar sesión desde la web si falta (M-08) | Su propio dueño y la API vía token |
| EDITOR | `editores/{uid}` (Firestore) | Permiso activo de escritura sobre ofertas compartidas | La consola de Firebase | Las reglas de Firestore |
| OFERTA | `ofertas/{id}` y `ofertas.json` | Precio publicado de un producto en una tienda | `ofertas/{id}`: una cuenta editora; `ofertas.json`: el cron del feed RSS (no escribe en Firestore) | Toda cuenta con sesión / búsqueda |
| PRODUCTO / TIENDA | Catálogo y `ofertas.json` | Artículo normalizado y comercio que publica el precio | El cron al procesar el feed o catálogo | La búsqueda y la ficha |
| PRECIO | `historial.json` | Precio registrado en una fecha determinada (M-02) | El cron, un punto por día | La gráfica de la web y `GET /api/productos/:id/historial` (`HISTORIAL_JSON`; sin serie, lista vacía); la app todavía no lo lee y ya no inventa una serie |
| REPORTE | `reportes/{id}` (Firestore) + foto opcional solo en el teléfono (`fotos_reportes/{uid}/{id}.jpg`, D-13) | Oferta capturada en tienda con zona o ubicación aproximada; la foto no se sube a la nube | El usuario autenticado en la app | Solo el `uid` dueño |
| ALERTA | `alertas/{id}` (Firestore; la API escribe el mismo documento, M-07) | Monto objetivo en centavos de un usuario para un producto | La app o `POST /api/alertas` | Solo el `uid` dueño. Ningún proceso las evalúa todavía (A-06) |
| FAVORITO | `favoritos/{id}` (Firestore / `localStorage` web) | Producto y tienda guardados para seguimiento rápido | La app cuando el usuario toca guardar | Solo el `uid` dueño |

## Reglas transversales

- Identificadores: UID de Firebase Auth para usuarios y UUID v4 para favoritos y reportes. Las alertas usan la ranura `{uid}_0` a `{uid}_49` (C-21): la app y `POST /api/alertas` toman la primera libre, y la API la crea con `create()` para no pisar una ocupada (409 `LIMITE_ALERTAS` con las 50 llenas).
- Fechas en UTC con formato ISO 8601; la app las muestra en hora local.
- Dinero: entero en centavos con moneda explícita (`MXN` por defecto) (M-01).
- Borrado: `ofertas` y `usuarios` no se borran desde el cliente (M-04); en cambio, cada usuario puede eliminar sus propios `reportes` (la app borra también su foto local), `alertas` y `favoritos` (M-06).
- Datos personales: solo correo, nombre y ubicación aproximada/zona del reporte, aislados por `uid`. La foto opcional del reporte nunca sale del teléfono (D-13).
