// apps/api/src/rutas/alertasRutas.js
const { Router } = require('express');
const alertasServicio = require('../servicios/alertasServicio');

const router = Router();

// POST /api/alertas — la identidad viene del token verificado (S4).
router.post('/', (req, res) => {
  // Crear exige correo verificado (como reportes en Firestore, C-16): frena
  // que cuentas desechables llenen el tope global de alertas.
  if (!req.usuario.correoVerificado) {
    res.status(403).json({
      error: 'Verifica tu correo para crear alertas.',
      codigo: 'CORREO_NO_VERIFICADO',
    });
    return;
  }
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
    const estado = Number(error.estado) || 400;
    const mensaje =
      estado >= 500
        ? 'Error interno.'
        : error.publico === false
          ? 'Solicitud inválida.'
          : error.message;
    res.status(estado).json({ error: mensaje, codigo: error.codigo || 'VALIDACION' });
  }
});

// GET /api/alertas — solo las alertas del usuario autenticado (S4).
router.get('/', (req, res) => {
  const alertas = alertasServicio.listarAlertas(req.usuario.uid);
  res.json({ total: alertas.length, alertas });
});

module.exports = router;
