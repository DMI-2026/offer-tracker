# Declaración de uso de IA · T3

**Alumno:** José Eduardo Casarrubias Alemán  
**Grupo:** 10.º C  
**Tarea:** Lista con tres estados

## Herramienta utilizada

Utilicé ChatGPT (Codex) como apoyo para planear, escribir y revisar partes del código de esta tarea. Revisé los cambios, los adapté al proyecto Cazaofertas y comprobé su funcionamiento antes de subirlos.

## Prompts principales

- Ayúdame a integrar la tarea 3 en el repositorio de mi equipo usando mi `Resultado<T>` de la T1.
- Crea un repositorio falso de ofertas que falle en la primera llamada y funcione al reintentar.
- Ayúdame a hacer una pantalla con `StatefulWidget`, `setState` y un `switch` exhaustivo.
- Agrega pruebas para comprobar los estados de carga, error y lista.
- Revisa que la entrega cumpla la lista de cotejo y la estrategia de ramas del repositorio.

## Qué acepté

- La separación en `Resultado`, entidad, repositorio falso y pantalla.
- El uso de `mounted` después de cada `await` y antes de llamar a `setState`.
- El `switch` exhaustivo sin `default` para representar los tres estados.
- La prueba de widgets que recorre carga, error, reintento y lista.
- Los mensajes de error en español sin mostrar excepciones ni stack traces.

## Qué cambié o adapté

- Cambié los ejemplos genéricos por ofertas y tiendas relacionadas con Cazaofertas.
- Adapté colores, tarjetas y textos al diseño que ya tenía la aplicación.
- Usé cinco productos de ejemplo y precios guardados como centavos enteros.
- Seguí la convención del equipo: issue 21 y rama `feat/21-lista-tres-estados`.
- Agregué una tarjeta en Inicio para abrir mi pantalla sin reemplazar las pantallas del equipo.

## Qué rechacé

- No usé Provider, Bloc ni Riverpod porque la consigna pide `StatefulWidget` y `setState`.
- No mostré el texto original de la excepción al usuario.
- No trabajé ni hice push directo sobre `main`.
- No oculté el uso de IA; los bloques apoyados por la herramienta están marcados con `// IA:`.

## Cómo lo probé

- Ejecuté `flutter analyze` sin errores.
- Ejecuté todas las pruebas de Flutter: 22 pruebas aprobadas.
- Ejecuté las 15 pruebas de la API y todas aprobaron.
- Ejecuté `scripts/check.sh` completo.
- Revisé visualmente las capturas de los tres estados:
  - [Cargando](evidencias/t3/cargando.png)
  - [Error con reintento](evidencias/t3/error.png)
  - [Lista con cinco ofertas](evidencias/t3/lista.png)

## Autoevaluación

| Criterio | Auto |
| --- | --- |
| Explico los tres estados de `Resultado` y el `switch` exhaustivo | Sí |
| Explico el ciclo `setState` → `build` y el uso de `mounted` | Sí |
| Muestro indicador, cinco tarjetas y un `switch` sin `default` | Sí |
| El error es legible y Reintentar llega a la lista | Sí |
| La app pasa análisis y pruebas; existen tres capturas | Sí |
| Hice al menos tres commits incrementales en una rama | Sí |
| Declaré el uso de IA y marqué sus bloques | Sí |
