// apps/api/test/ayudas/firestoreFalso.js
// Doble mínimo de Firestore (firebase-admin) para la colección de alertas:
// set, create, consulta por uid y conteos. `escribir` permite retrasar o
// fallar la escritura para probar que la API espera a Firestore.
// `create` falla con el código gRPC 6 (ALREADY_EXISTS) si el documento ya
// existe, como firebase-admin (C-21: no pisar una ranura ocupada).

function crearFirestoreFalso({ iniciales = {}, escribir } = {}) {
  const documentos = new Map(Object.entries(iniciales));

  function consulta(filtro) {
    const coincidentes = () =>
      [...documentos.entries()].filter(([, datos]) => filtro(datos));
    return {
      async get() {
        return {
          docs: coincidentes().map(([id, datos]) => ({ id, data: () => datos })),
        };
      },
      count() {
        return {
          async get() {
            return { data: () => ({ count: coincidentes().length }) };
          },
        };
      },
    };
  }

  return {
    documentos,
    collection(nombre) {
      if (nombre !== 'alertas') throw new Error(`colección inesperada: ${nombre}`);
      return {
        ...consulta(() => true),
        doc(id) {
          return {
            async set(datos) {
              if (escribir) await escribir(id, datos);
              documentos.set(id, datos);
            },
            async create(datos) {
              if (escribir) await escribir(id, datos);
              if (documentos.has(id)) {
                const error = new Error(`6 ALREADY_EXISTS: Document already exists: alertas/${id}`);
                error.code = 6;
                throw error;
              }
              documentos.set(id, datos);
            },
          };
        },
        where(campo, operador, valor) {
          if (campo !== 'uid' || operador !== '==') {
            throw new Error(`consulta inesperada: ${campo} ${operador}`);
          }
          return consulta((datos) => datos.uid === valor);
        },
      };
    },
  };
}

module.exports = { crearFirestoreFalso };
