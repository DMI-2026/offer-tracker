// apps/api/src/app.js
const express = require('express');
const productosRutas = require('./rutas/productosRutas');
const alertasRutas = require('./rutas/alertasRutas');

const app = express();

app.use(express.json());

// Endpoint de salud
app.get('/api/salud', (req, res) => {
  res.json({
    estado: 'ok',
    servicio: 'cazaofertas-api',
    fecha: new Date().toISOString(),
  });
});

// Rutas principales (Fase 1 del SOW)
app.use('/api/productos', productosRutas);
app.use('/api/alertas', alertasRutas);

module.exports = app;
