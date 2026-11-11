# INTEGRACIONES (docs/03-integraciones.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| I-01 | Ningún secreto vive en el repositorio; la configuración de Firebase de la app sí se versiona | Secretos en un archivo versionado | Lo que ya se subió sigue expuesto aunque se borre |
| I-02 | Los precios se piden desde el backend, nunca desde la app | La app llamando directo a cada tienda | La llave de la fuente queda en el servidor y se puede cachear |
| I-03 | Todo dato externo se cachea 6 horas | Sin caché | Evita agotar el límite gratuito y responde aunque la fuente falle |

## Familias y orden en el roadmap

| Orden | Familia | Integración | Para qué | Fase del SOW |
| --- | --- | --- | --- | --- |
| 1 | Autenticación | Firebase Auth | Iniciar sesión sin guardar contraseñas | Fase 3 |
| 2 | Datos de precios | API de agregador de tiendas | Ofertas por producto y por tienda | Fase 1 |
| 3 | Notificaciones | Firebase Cloud Messaging | Aviso de bajada de precio | Fase 2 |
| 4 | Base de datos | PostgreSQL en la nube | Persistir usuarios, precios y alertas | Fase 1 |

## Detalle por integración

### API de precios
- Datos que viajan: nombre del producto buscado y lista de ofertas (tienda, precio, moneda, fecha).
- Credenciales: llave en variable de entorno del backend (`.env`, nunca en el repo).
- Si falla: se sirve la caché de las últimas 6 horas y se marca la hora del dato; a los 3 fallos seguidos se avisa al equipo.
- Límite y costo: plan gratuito con tope mensual de peticiones; se mide el consumo en el panel de la API.
- Cómo se prueba: prueba del backend con una respuesta simulada y una prueba manual documentada en el PR.

### Firebase Auth
- Datos que viajan: correo, nombre y token de sesión.
- Credenciales: `google-services.json` / `firebase_options.dart` versionados (solo identifican el proyecto); la llave de servicio de administrador nunca se sube.
- Si falla: la app deja continuar en modo invitado (solo buscar) sin guardar favoritos ni alertas.

### Firebase Cloud Messaging
- Datos que viajan: token del dispositivo y el texto del aviso.
- Si falla: la alerta queda guardada en la base y se muestra en la lista al abrir la app (R-03).
