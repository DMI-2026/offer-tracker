# PRD · Producto (docs/02-prd.md)

## Tabla de decisiones

| # | Decisión | Alternativa descartada | Por qué |
| --- | --- | --- | --- |
| P-01 | La búsqueda es la pantalla inicial de la app. Cambió (2026-12-07): la app abre en Inicio (categorías, acceso a Buscar y a Mis alertas) y Buscar es la segunda pestaña | Pantalla de inicio con categorías | El usuario llega con un producto en mente; un toque menos para su objetivo |
| P-02 | La comparación muestra solo tiendas con precio vigente | Mostrar también tiendas sin precio | Un renglón vacío confunde y hace dudar del dato |
| P-03 | La alerta se registra solo con sesión iniciada | Alertas anónimas por correo | Necesitamos saber a qué dispositivo enviar el push (D-05) |
| P-04 | Los favoritos se guardan en la nube | Guardarlos en el celular | Cambiar de teléfono no debe perder la lista |

## Historias de usuario

### H-01 · Buscar y comparar
Como persona que quiere comprar un producto, quiero buscarlo y ver las ofertas ordenadas por precio para elegir dónde comprarlo.

- Módulo del SOW: Buscar y comparar · fase 1 · Prioridad: alta.
- Criterio 1: con la consulta "audífonos" la lista muestra al menos 3 tiendas distintas ordenadas de menor a mayor precio.
- Criterio 2: cada renglón muestra tienda, precio y hora de actualización; la búsqueda responde en menos de 2 s.

### H-02 · Historial de precio
Como persona que duda si el precio es buen momento, quiero ver cómo se movió el precio las últimas semanas para decidir si compro ahora.

- Módulo del SOW: Historial y alertas · fase 2 · Prioridad: media.
- Criterio 1: la gráfica muestra un punto por día de los últimos 30 días.
- Criterio 2: si no hay historial, la pantalla dice "sin datos suficientes" y no muestra una gráfica vacía.

### H-03 · Alerta de bajada de precio
Como persona con una sesión iniciada, quiero pedir un aviso cuando el precio baje de un monto para no revisar la app todos los días.

- Módulo del SOW: Historial y alertas · fase 2 · Prioridad: alta.
- Criterio 1: al guardar la alerta, la app confirma con el monto y el producto en menos de 1 s.
- Criterio 2: cuando una oferta del día cuyo título contiene la búsqueda llega al monto o menos, llega una notificación push al dispositivo Android en la siguiente revisión de la API (cada 30 minutos), si los avisos están activos (D-15). En iOS no hay push (la app no tiene configuración de Firebase para iOS) y en la web la alerta solo avisa mientras la página está abierta.

### H-04 · Favoritos
Como persona registrada, quiero guardar productos favoritos para ver sus precios actuales sin buscarlos otra vez.

- Módulo del SOW: Cuenta y favoritos · fase 3 · Prioridad: media.
- Criterio 1: la lista de favoritos se ve igual al iniciar sesión en otro dispositivo.
- Criterio 2: quitar un favorito pide confirmación y desaparece de la lista en menos de 1 s.

## Criterios de aceptación (forma Dado/Cuando/Entonces)

- Dado que no hay sesión, cuando toco "Crear alerta", entonces la app me manda a iniciar sesión y conserva el producto buscado. (2026-12-07: la app no se puede usar sin sesión, así que el caso no ocurre; en la web las alertas son locales del navegador y no piden sesión.)
- Dado que la fuente de precios no responde, cuando abro la ficha, entonces veo la última hora de actualización y los precios guardados.

## Requisitos no funcionales

1. **Seguridad:** el token de sesión se guarda en almacenamiento seguro del dispositivo, nunca en texto plano ni en el repositorio (C-05).
2. **Privacidad:** solo se piden correo y nombre; no se guardan datos de tarjeta porque no hay pagos (D-07).
3. **Rendimiento:** la búsqueda responde en menos de 2 s con 50 usuarios simultáneos.
4. **Accesibilidad:** todo texto tiene contraste mínimo 4.5:1 y las imágenes tienen descripción.
5. **Disponibilidad:** si la fuente de precios falla, la app sigue mostrando el último dato guardado (R-01).

## Fuera de alcance

Pagos en línea (D-07), cupones y comparación de envíos.

La versión web estaba fuera de alcance, pero se construyó y está publicada en GitHub Pages (`apps/web`, 2026-12-07) con un alcance menor que la app: ofertas del día de `datos/ofertas.json` (D-14), guardados y alertas en el navegador (avisan solo con la página abierta) e inicio de sesión con la misma cuenta. Con sesión permite reportar precios (ranura `{uid}_N`, máximo 100, y foto reducida en la nube solo del dueño, #116); no tiene avisos push.
