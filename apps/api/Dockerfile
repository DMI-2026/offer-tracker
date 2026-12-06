# API de Cazaofertas. Imagen multiarquitectura (amd64 y arm64): el servidor de
# Oracle es ARM. El digest fija la imagen exacta; para actualizar Node,
# `docker buildx imagetools inspect node:22-alpine` y cambia el digest.
FROM node:22-alpine@sha256:4e5e4d771c83a7427bf92fa7706b43a3bb0e0374ff2583319a4af2e46e05e694

ENV NODE_ENV=production \
    PORT=3000

WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY src ./src

# Sin root. El Compose del servidor cambia el UID por el del dueño de la llave.
USER node
EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD wget -q -O /dev/null "http://127.0.0.1:${PORT}/api/salud" || exit 1

CMD ["node", "src/index.js"]
