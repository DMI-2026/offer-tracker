// apps/api/src/dominio/errors.js
// Errores de dominio con estado HTTP y código estable. Las rutas deciden qué
// parte del mensaje es segura para el cliente.

class AppError extends Error {
  constructor(mensaje, { estado = 400, codigo = 'VALIDACION', publico = true } = {}) {
    super(mensaje);
    this.name = 'AppError';
    this.estado = estado;
    this.codigo = codigo;
    this.publico = publico;
  }
}

function esAppError(error) {
  return error instanceof AppError
    || (error && typeof error.estado === 'number' && typeof error.codigo === 'string');
}

module.exports = { AppError, esAppError };
