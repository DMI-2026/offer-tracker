// apps/api/src/app.js
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const productosRutas = require('./rutas/productosRutas');
const alertasRutas = require('./rutas/alertasRutas');
const { middlewareVerificarToken } = require('./servicios/autenticacionServicio');

/**
 * Fábrica de la app para poder inyectar dobles en las pruebas (S4, F3).
 * @param {{verificarToken?: Function, opcionesProveedor?: object}} dependencias
 */
function crearApp({ verificarToken, opcionesProveedor } = {}) {
  const app = express();
  app.locals.opcionesProveedor = opcionesProveedor;

  app.use(cors());
  app.use(express.json());

  app.get('/api/salud', (_req, res) => {
    res.json({
      estado: 'ok',
      servicio: 'cazaofertas-api',
      fecha: new Date().toISOString(),
    });
  });

  app.use('/api/productos', productosRutas);
  app.use('/api/alertas', middlewareVerificarToken({ verificarToken }), alertasRutas);

  return app;
}

const app = crearApp();

module.exports = app;
module.exports.crearApp = crearApp;
