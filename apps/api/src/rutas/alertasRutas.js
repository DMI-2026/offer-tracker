// apps/api/src/rutas/alertasRutas.js
const { Router } = require('express');
const alertasServicio = require('../servicios/alertasServicio');

const router = Router();

// POST /api/alertas — la identidad viene del token verificado (S4).
router.post('/', (req, res) => {
  try {
    const { productoId, montoObjetivoCentavos, moneda } = req.body || {};
    const alerta = alertasServicio.crearAlerta({
      usuarioId: req.usuario.uid,
      productoId,
      montoObjetivoCentavos,
      moneda,
    });
    res.status(201).json({
      mensaje: 'Alerta registrada con éxito',
      alerta,
    });
  } catch (error) {
    res.status(Number(error.estado) || 400).json({ error: error.message });
  }
});

// GET /api/alertas — solo las alertas del usuario autenticado (S4).
router.get('/', (req, res) => {
  const alertas = alertasServicio.listarAlertas(req.usuario.uid);
  res.json({ total: alertas.length, alertas });
});

module.exports = router;
