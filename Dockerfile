# syntax=docker/dockerfile:1
FROM node:22-bookworm-slim AS build
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential cmake python3 ca-certificates pkg-config libfontconfig1-dev \
    && rm -rf /var/lib/apt/lists/*
ENV npm_config_nodedir=/usr/local
COPY package.json package-lock.json ./
RUN npm ci
COPY tsconfig.json ./
COPY src ./src
COPY scripts ./scripts
RUN npm run build
RUN npm prune --omit=dev

FROM node:22-bookworm-slim AS runtime
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates fontconfig libfreetype6 libstdc++6 libgcc-s1 fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*
ENV NODE_ENV=production BACKEND_PORT=3000 LOCAL_DB=true \
    MONGODB_DATABASE_NAME=tsugu-bangdream-bot UV_THREADPOOL_SIZE=4
COPY --from=build --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
COPY --chown=node:node package.json ./
COPY --chown=node:node scripts/test-native.cjs scripts/test-render-workers.cjs ./scripts/
COPY --chown=node:node assets ./assets
COPY --chown=node:node config ./config
COPY --chown=node:node MYCX_1000 ./MYCX_1000
COPY --chown=node:node 947.jpeg all.6.json ./
RUN test -f config/fuzzy_search_settings.json && mkdir -p cache data/event-settlements logs && chown -R node:node /app
USER node
EXPOSE 3000
HEALTHCHECK --interval=15s --timeout=5s --start-period=60s --retries=3 \
    CMD node -e "fetch('http://127.0.0.1:'+(process.env.BACKEND_PORT||3000)+'/healthz',{signal:AbortSignal.timeout(4000)}).then(r=>{if(!r.ok)process.exit(1)}).catch(()=>process.exit(1))"
CMD ["node", "-r", "dotenv/config", "dist/app.js"]
