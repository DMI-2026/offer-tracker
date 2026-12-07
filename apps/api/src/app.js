// apps/api/src/app.js
try {
  require('dotenv').config();
} catch (error) {
  // dotenv es opcional en pruebas locales; en producción se instala con npm ci.
}
const express = require('express');
const productosRutas = require('./rutas/productosRutas');
const { crearAlertasRutas } = require('./rutas/alertasRutas');
const { crearAuthRutas } = require('./rutas/authRutas');
const { middlewareVerificarToken } = require('./servicios/autenticacionServicio');
const {
  cabecerasSeguridad,
  crearCors,
  crearLimitador,
  manejadorNoEncontrado,
  manejadorErrores,
} = require('./seguridad');

/**
 * Fábrica de la app para poder inyectar dobles en las pruebas (S4, F3).
 * @param {{verificarToken?: Function, opcionesProveedor?: object, rutaHistorial?: string, limites?: object, alertas?: object}} dependencias
 */
function crearApp({ verificarToken, opcionesProveedor, rutaHistorial, limites, auth, alertas } = {}) {
  const app = express();
  const topes = {
    global: Number(process.env.RATE_LIMIT_GLOBAL) || 120,
    productos: Number(process.env.RATE_LIMIT_PRODUCTOS) || 60,
    alertas: Number(process.env.RATE_LIMIT_ALERTAS) || 30,
    auth: Number(process.env.RATE_LIMIT_AUTH) || 12,
    ...(limites || {}),
  };

  app.disable('x-powered-by');
  app.set('json escape', true);
  if (process.env.TRUST_PROXY === '1') app.set('trust proxy', 1);
  app.locals.opcionesProveedor = opcionesProveedor;
  // Sin valor, productosServicio usa HISTORIAL_JSON (o apps/web/datos).
  app.locals.rutaHistorial = rutaHistorial;

  app.use(cabecerasSeguridad);
  app.use(crearCors());
  app.use(crearLimitador({ max: topes.global, nombre: 'global' }));
  app.use(express.json({ limit: '16kb' }));

  app.get('/api/salud', (_req, res) => {
    res.json({ estado: 'ok', servicio: 'cazaofertas-api' });
  });

  app.use('/api/productos', crearLimitador({ max: topes.productos, nombre: 'productos' }), productosRutas);
  app.use(
    '/api/auth',
    crearLimitador({ max: topes.auth, nombre: 'auth' }),
    crearAuthRutas({ verificarToken, ...(auth || {}) })
  );
  app.use(
    '/api/alertas',
    crearLimitador({ max: topes.alertas, nombre: 'alertas' }),
    middlewareVerificarToken({ verificarToken }),
    crearAlertasRutas({ servicio: alertas })
  );

  app.use(manejadorNoEncontrado);
  app.use(manejadorErrores);

  return app;
}

const app = crearApp();

module.exports = app;
module.exports.crearApp = crearApp;
