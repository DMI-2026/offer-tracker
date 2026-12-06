// apps/api/src/rutas/alertasRutas.js
const { Router } = require('express');
const alertasServicio = require('../servicios/alertasServicio');

function responderError(res, error) {
  const estado = Number(error.estado) || 400;
  const mensaje =
    estado >= 500
      ? 'Error interno.'
      : error.publico === false
        ? 'Solicitud inválida.'
        : error.message;
  res.status(estado).json({ error: mensaje, codigo: error.codigo || 'VALIDACION' });
}

/**
 * @param {{servicio?: {crearAlerta: Function, listarAlertas: Function}}} [dependencias]
 */
function crearAlertasRutas({ servicio = alertasServicio } = {}) {
  const router = Router();

  // POST /api/alertas — la identidad viene del token verificado (S4).
  router.post('/', async (req, res) => {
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
      const alerta = await servicio.crearAlerta({
        usuarioId: req.usuario.uid,
        productoId,
        montoObjetivoCentavos,
        moneda,
      });
      res.status(201).json({ mensaje: 'Alerta registrada con éxito', alerta });
    } catch (error) {
      responderError(res, error);
    }
  });

  // GET /api/alertas — solo las alertas del usuario autenticado (S4).
  router.get('/', async (req, res) => {
    try {
      const alertas = await servicio.listarAlertas(req.usuario.uid);
      res.json({ total: alertas.length, alertas });
    } catch (error) {
      responderError(res, error);
    }
  });

  return router;
}

module.exports = { crearAlertasRutas };
