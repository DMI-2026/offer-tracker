# Checklist de entrega

Marca cada punto antes de abrir el PR final hacia `dev`.

1. [ ] La app web abre en `http://localhost:8095` sin errores en la consola.
2. [ ] `./scripts/check.sh` termina en `OK`.
3. [ ] `cd apps/web && node --test tests/` pasa en verde.
4. [ ] `cd apps/api && node --test` pasa en verde y `cd apps/mobile && flutter test` también.
5. [ ] `apps/web/index.html` carga los scripts en orden `iconos.js`, `datos.js`, `app.js`.
6. [ ] Todos los botones que solo muestran un icono tienen `aria-label` descriptivo.
7. [ ] El enlace «Saltar al contenido» aparece al tabular y lleva a `#app`.
8. [ ] `lang="es"`, `title` y `meta description` describen la app.
9. [ ] `manifest.json` y `assets/icono.svg` responden 200 y el icono se ve en DevTools.
10. [ ] `AGENTS.md` tiene 20 líneas o menos y no hay secretos ni `.env` en el repositorio.
