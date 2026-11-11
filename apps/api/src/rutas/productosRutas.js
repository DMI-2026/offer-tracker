// apps/api/src/rutas/productosRutas.js
const { Router } = require('express');
const productosServicio = require('../servicios/productosServicio');

const router = Router();

// GET /api/productos?q=
router.get('/', (req, res) => {
  const consulta = req.query.q || '';
  const ofertas = productosServicio.buscarOfertas(consulta);
  res.json({
    consulta,
    total: ofertas.length,
    ofertas,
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

