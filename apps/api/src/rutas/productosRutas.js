// apps/api/src/rutas/productosRutas.js
const { Router } = require('express');
const productosServicio = require('../servicios/productosServicio');
const { envolverAsync } = require('../seguridad');

const MAX_CONSULTA = 80;

const router = Router();

// GET /api/productos?q=
router.get('/', envolverAsync(async (req, res) => {
  const consulta =
    typeof req.query.q === 'string' ? req.query.q.slice(0, MAX_CONSULTA) : '';
  const { ofertas, fuente, aviso } =
    await productosServicio.buscarOfertasRemotas(
      consulta,
      req.app.locals.opcionesProveedor,
    );
  res.set('Cache-Control', 'public, max-age=60, stale-while-revalidate=300');
  res.json({
    consulta,
    total: ofertas.length,
    ofertas,
    fuente,
    ...(aviso ? { aviso } : {}),
  });
}));

// GET /api/productos/:id/historial
router.get('/:id/historial', (req, res) => {
  const id = String(req.params.id || '').slice(0, 120);
  const historial = productosServicio.obtenerHistorial(id);
  res.set('Cache-Control', 'public, max-age=300');
  res.json({
    productoId: id,
    fuente: 'demostracion',
    historial,
  });
});

module.exports = router;

