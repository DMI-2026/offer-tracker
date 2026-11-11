// apps/api/src/index.js
const app = require('./app');

const PUERTO = process.env.PORT || 3000;

const servidor = app.listen(PUERTO, () => {
  console.log(`Servidor de Cazaofertas escuchando en http://localhost:${PUERTO}`);
});

function cerrar() {
  console.log('Cerrando servidor...');
  servidor.close(() => {
    console.log('Servidor cerrado.');
    process.exit(0);
  });
}

process.on('SIGTERM', cerrar);
process.on('SIGINT', cerrar);

