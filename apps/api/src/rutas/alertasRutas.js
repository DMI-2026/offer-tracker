// apps/api/src/rutas/alertasRutas.js
const { Router } = require('express');
const alertasServicio = require('../servicios/alertasServicio');

const router = Router();

// POST /api/alertas
router.post('/', (req, res) => {
  try {
    const { usuarioId, productoId, montoObjetivoCentavos, moneda } = req.body || {};
    const alerta = alertasServicio.crearAlerta({
      usuarioId,
      productoId,
      montoObjetivoCentavos,
      moneda,
    });
    res.status(201).json({
      mensaje: 'Alerta registrada con éxito',
      alerta,
    });
  } catch (error) {
    res.status(400).json({ error: error.message });
  }
});

// GET /api/alertas
router.get('/', (_req, res) => {
  const alertas = alertasServicio.listarAlertas();
  res.json({ total: alertas.length, alertas });
});

module.exports = router;

