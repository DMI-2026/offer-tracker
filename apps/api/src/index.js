// apps/api/src/index.js
try {
  require('dotenv').config();
} catch (error) {
  // dotenv es opcional en pruebas locales; en producción se instala con npm ci.
}
const { validarEntorno } = require('./seguridad');

// Antes de escuchar: una configuración de producción insegura no arranca.
validarEntorno();
const app = require('./app');
const { programarAvisos } = require('./servicios/avisosServicio');

const PUERTO = Number(process.env.PORT || 3000);

const servidor = app.listen(PUERTO, () => {
  console.log(`Servidor de Cazaofertas escuchando en http://localhost:${PUERTO}`);
});
// Evita conexiones colgadas (slowloris) y limita el tiempo total de request.
servidor.headersTimeout = 20000;
servidor.requestTimeout = 30000;
servidor.keepAliveTimeout = 5000;
servidor.maxConnections = 1024;
servidor.maxRequestsPerSocket = 200;

// Avisos push de alertas (A-03): solo con AVISOS_ALERTAS=1 y ALERTAS_DB=firestore.
const avisos = programarAvisos();

function cerrar() {
  console.log('Cerrando servidor...');
  if (avisos) avisos.detener();
  servidor.close(() => {
    console.log('Servidor cerrado.');
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10000).unref();
}

process.on('SIGTERM', cerrar);
process.on('SIGINT', cerrar);
