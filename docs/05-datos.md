# MODELO DE DATOS (docs/05-datos.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| M-01 | El precio se guarda en centavos enteros | Número decimal | Evita errores de redondeo en las comparaciones |
| M-02 | Cada precio es una fila nueva con su fecha | Un solo precio que se sobrescribe | Sin historial no hay gráfica ni alertas |
| M-03 | Las alertas se marcan como atendidas, no se borran | Borrarlas al disparar | El usuario puede revisar cuándo se le avisó |
| M-04 | Las ofertas y perfiles en Firestore nunca se eliminan desde la app | Permitir borrado al cliente | Conserva evidencia y evita pérdidas accidentales durante el proyecto |
| M-05 | El rol editor existe como documento `editores/{uid}` | Campo editable dentro del perfil | Una persona no puede asignarse permisos a sí misma |

## ERD conceptual

```mermaid
erDiagram
  USUARIO ||--o{ ALERTA : crea
  USUARIO ||--o{ FAVORITO : guarda
  PRODUCTO ||--o{ PRECIO : tiene
  TIENDA ||--o{ PRECIO : publica
  PRODUCTO ||--o{ ALERTA : vigila
  PRODUCTO ||--o{ FAVORITO : recibe
  USUARIO ||--o| EDITOR : puede_tener
  EDITOR ||--o{ OFERTA : publica
```

## Diccionario breve

| Entidad | Qué representa | Quién la crea | Quién la lee |
| --- | --- | --- | --- |
| USUARIO | Persona con sesión iniciada | Firebase Auth, al registrarse | La API en cada petición protegida |
| PRODUCTO | El artículo buscado, con nombre normalizado | El cron al encontrar coincidencias | La búsqueda de la app |
| TIENDA | Comercio que publica un precio | El cron a partir de la fuente | La ficha del producto |
| PRECIO | El precio de un producto en una tienda, en una fecha | El cron cada 30 minutos | La gráfica de historial |
| ALERTA | El monto objetivo de un usuario para un producto | La app cuando el usuario la pide | El cron al evaluar bajadas |
| FAVORITO | Producto guardado por un usuario | La app | La lista de favoritos |
| OFERTA | Precio compartido de un producto en una tienda | Una cuenta editora | Toda cuenta con sesión |
| EDITOR | Permiso de escritura asociado al UID de Auth | La consola de Firebase | Las reglas de Firestore |

## Reglas transversales

- Identificadores: UUID generados por el servidor.
- Fechas en UTC con formato ISO 8601; la app las muestra en hora local.
- Dinero: entero en centavos con moneda explícita (MXN por defecto) (M-01).
- Borrado: nada se borra en duro salvo la cuenta del usuario, que arrastra en cascada sus alertas y favoritos.
- Datos personales: correo y nombre se eliminan al borrar la cuenta; los precios históricos se conservan sin dueño.
