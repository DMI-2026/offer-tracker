# Release notes · v1.0 (apps/web/docs/release-notes.md)

Primera versión del comparador Cazaofertas: busca un producto, compara el
precio entre tiendas y guarda favoritos y alertas.

## Qué trae

### App móvil (Flutter)

- Búsqueda real contra Express con estados de carga, vacío, error y reintento.
- Navegación inferior con Inicio, Buscar, Favoritos, Alertas y Perfil.
- Tema propio: color, tipografía, espaciado y componentes reutilizables.
- Ajustes con recordatorio diario a las 9:00 y notificación de prueba.
- Permiso de notificaciones pedido en contexto, con los tres estados
  (concedido, denegado y denegado para siempre) y acceso a los ajustes del
  sistema.
- 20 pruebas de Flutter en verde.

### Backend (Express)

- Endpoints de productos, ofertas, historial, favoritos y alertas.
- Datos de ejemplo con montos en centavos y el mismo contrato que consume la
  app.
- 15 pruebas con `node --test` en verde.

### App web (PWA)

- Shell de una sola página con vistas de inicio, favoritos, alertas y perfil.
- `manifest.json` instalable con iconos 192 y 512.
- Service worker: caché del shell, imágenes network-first y apertura sin
  conexión.
- Ficha de producto con trampa de foco y cierre con `Escape` en orden
  ficha → filtros → sesión.
- Respaldo visual cuando una imagen de producto no carga.
- Módulos de cálculo puros (`util`, `estado`, `filtros`, `cuentas`) probados en
  Node.

### Documentación

- `docs/01-alcance.md` a `docs/06-convenciones.md` con decisiones numeradas.
- `docs/estado.md` con la matriz F1–F7, S1–S8 y P1–P3 y las historias
  priorizadas.
- `docs/permisos.md` con el detalle del permiso de notificaciones.
- Guías de la app web: integraciones, arquitectura, cómo correr en local,
  smoke test, revisiones e informe de revisión.

## Cómo probarla

```bash
# Backend
cd apps/api && node src/index.js

# App móvil (emulador Pixel 8a, Android 15)
adb reverse tcp:3001 tcp:3001
cd apps/mobile && flutter run --dart-define=API_BASE_URL=http://localhost:3001

# App web
cd apps/web && python -m http.server 8095
```

El backend usa el puerto 3001 porque el 3000 está ocupado por Grafana en el
equipo de desarrollo.

## Qué falta

- **Notificaciones en teléfono físico:** falta la captura de los tres estados
  del permiso. En emulador están verificados.
- **App web con datos reales:** el catálogo de la web sigue siendo de ejemplo;
  falta conectarla a `apps/api`.
- **Alertas de precio automáticas:** hoy la alerta se guarda; el aviso se
  dispara desde la app, no desde el backend con un job programado.
- **Cuentas:** no hay registro ni inicio de sesión real; la sesión es local.
- **Imágenes:** Unsplash se usa con URLs públicas; falta un campo de imagen en
  la API para que cada producto traiga la suya.
- **Accesibilidad:** falta la revisión con lector de pantalla en la app móvil.
- **PRs de la app web:** las ramas `integracion/*` están pendientes de revisión
  y aprobación de otra persona del equipo.

## Notas de actualización

No hay versión anterior. Para actualizar desde una copia local: `git pull` en
`dev`, `flutter pub get` en `apps/mobile` y recargar la app web dos veces (la
primera deja el service worker nuevo en espera, la segunda lo activa).
