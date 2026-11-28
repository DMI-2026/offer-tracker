// apps/api/src/rutas/productosRutas.js
const { Router } = require('express');
const productosServicio = require('../servicios/productosServicio');

const router = Router();

// GET /api/productos?q=
router.get('/', async (req, res) => {
  const consulta = req.query.q || '';
  const { ofertas, fuente, aviso, detalle } =
    await productosServicio.buscarOfertasRemotas(
      consulta,
      req.app.locals.opcionesProveedor,
    );
  res.json({
    consulta,
    total: ofertas.length,
    ofertas,
    fuente,
    ...(aviso ? { aviso } : {}),
    ...(detalle ? { detalle } : {}),
  });
});

// GET /api/productos/:id/historial
router.get('/:id/historial', (req, res) => {
  const { id } = req.params;
  const historial = productosServicio.obtenerHistorial(id);
  res.json({
    productoId: id,
    historial,
  });
});

module.exports = router;

