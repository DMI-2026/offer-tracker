# ARQUITECTURA (docs/04-arquitectura.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| A-01 | La app habla con una sola API propia | La app leyendo la base de datos | Las reglas de negocio y la llave de precios viven en un solo lugar |
| A-02 | Un solo backend monolítico con módulos | Microservicios separados | Un equipo de cuatro personas no sostiene varios despliegues |
| A-03 | Un trabajo programado (cron) cada 30 minutos actualiza precios y evalúa alertas | Actualizar solo cuando el usuario abre la app | Las alertas deben dispararse aunque nadie esté usando la app |
| A-04 | Capas explícitas: dominio (reglas puras) → aplicación (servicios) → infraestructura (proveedores/persistencia) → http (rutas y DTO) | Lógica mezclada en rutas y widgets | La validación se prueba sin red y las rutas solo orquestan |

## Cómo se compone

```mermaid
flowchart LR
  A[App Flutter] --> B[API Node + Express]
  B --> C[(PostgreSQL)]
  B --> D[API de precios]
  B --> E[Firebase Auth]
  F[Cron de precios] --> B
  B --> G[Firebase Cloud Messaging]
```

- **App Flutter:** pantallas de búsqueda, ficha con historial, favoritos y alertas.
- **API Express:** valida la sesión, cachea precios y expone los endpoints de la fase 1 a 3.
- **PostgreSQL:** productos, tiendas, precios históricos, favoritos y alertas.
- **Firebase Auth:** emite y valida la identidad del usuario.
- **Cron de precios:** recorre productos vigilados y registra cada precio nuevo.
- **FCM:** entrega el aviso de bajada de precio al dispositivo.

## Cómo escala

- Primer cuello de botella: la llamada a la fuente de precios. Se resuelve con la caché de 6 horas (I-03) y procesando productos en lotes.
- La búsqueda se pagina; no se agrega caché en memoria hasta superar 500 usuarios al día.
- No se optimiza la gráfica de historial hasta que haya más de 10 000 precios guardados.

## Cómo se aísla

- Autenticación: Firebase Auth emite el token; la API lo verifica en cada petición protegida.
- Autorización: cada usuario solo lee y escribe sus favoritos y alertas; la API filtra por el identificador del token y nunca por un parámetro del cliente.
- Secretos: llaves de la fuente de precios y de administrador de Firebase solo en variables de entorno del servidor (I-01).
- Datos personales: solo correo, nombre y token de dispositivo; se eliminan al borrar la cuenta.
