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

// GET /api/productos/:id/historial — historial real (historial.json); sin
// archivo o sin serie responde la lista vacía con fuente «sin-historial».
router.get('/:id/historial', envolverAsync(async (req, res) => {
  const id = recortar(req.params.id, 120);
  if (!id || /[\u0000-\u001f\u007f]/.test(id)) {
    res.status(400).json({ error: 'Producto inválido.', codigo: 'VALIDACION' });
    return;
  }
  const rutaHistorial = req.app.locals.rutaHistorial;
  const { fuente, historial, actualizadoEn } = await productosServicio.obtenerHistorial(
    id,
    rutaHistorial ? { ruta: rutaHistorial } : undefined,
  );
  res.set('Cache-Control', 'public, max-age=300');
  res.json({
    productoId: id,
    fuente,
    historial,
    ...(actualizadoEn ? { actualizadoEn } : {}),
  });
}));

module.exports = router;

