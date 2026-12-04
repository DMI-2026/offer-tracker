// apps/api/src/rutas/productosRutas.js
const { Router } = require('express');
const productosServicio = require('../servicios/productosServicio');
const { envolverAsync } = require('../seguridad');
const { LIMITES, recortar } = require('../dominio/validacion');

const router = Router();

// GET /api/productos?q=
router.get('/', envolverAsync(async (req, res) => {
  const consulta =
    typeof req.query.q === 'string' ? recortar(req.query.q, LIMITES.busquedaMax) : '';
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
  const id = recortar(req.params.id, 120);
  if (!id || /[\u0000-\u001f\u007f]/.test(id)) {
    res.status(400).json({ error: 'Producto inválido.', codigo: 'VALIDACION' });
    return;
  }
  const historial = productosServicio.obtenerHistorial(id);
  res.set('Cache-Control', 'public, max-age=300');
  res.json({
    productoId: id,
    fuente: 'demostracion',
    historial,
  });
});

module.exports = router;

