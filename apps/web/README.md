# Cazaofertas · web

App estática (HTML, CSS y JavaScript nativo) sin paso de compilación.

## Estructura

- `index.html`: pantalla y puntos de montaje.
- `legal.html`: aviso legal y privacidad.
- `css/`: fuentes, base, componentes, responsive y ajustes.
- `js/`: dominio puro (`util`, `estado`, `filtros`, `cuentas`), servicios
  (`auth`, `ofertas`, `api`, `notificaciones`, `pwa`) y UI (`app/`).
- `js/app/contexto.js`: estado y helpers compartidos.
- `js/app/inicio.js`: búsqueda, tarjetas e historial.
- `js/app/listas.js`: favoritos, alertas, perfil y navegación.
- `js/app/ficha.js`: detalle de producto.
- `js/app/acceso.js`: login/registro.
- `js/app.js`: arranque y cableado de eventos.
- `sw.js`: caché y modo sin conexión.
- `tests/`: pruebas con `node --test`.

## Desarrollo

```bash
cd apps/web
python3 -m http.server 8095
```

Abre `http://localhost:8095`. No requiere dependencias.

## Pruebas

```bash
node --test
```

## Documentación

- `docs/04-arquitectura.md`: capas y flujos.
- `docs/despliegue.md`: publicación y configuración de Firebase.
- `docs/03-integraciones.md`: ofertas, tipografías y legal.
- `../../SECURITY.md`: controles y configuración externa.
