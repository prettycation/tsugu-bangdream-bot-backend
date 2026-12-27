# syntax=docker/dockerfile:1

FROM python:3.11-slim-bookworm AS predict
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 PREDICT_PORT=8080 \
    OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1
WORKDIR /app/predict
COPY predict/requirements.txt ./
RUN pip install --no-cache-dir --only-binary=:all: -r requirements.txt
COPY predict/ ./
COPY scripts/start-predict.sh /usr/local/bin/start-predict
RUN mkdir -p data outputs && chown -R 1000:1000 /app/predict
USER 1000:1000
EXPOSE 8080
CMD ["sh", "/usr/local/bin/start-predict"]

# The source stage contains the pinned submodules. Prepare the kernel patch
# idempotently so both the Node and Rust images use the same kernel revision.
FROM node:22-bookworm-slim AS source
WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*
COPY . .
RUN mkdir -p tsugu-wasm-plugin \
    && git init -q bangdream-optimize-portTsugu \
    && git -C bangdream-optimize-portTsugu add crates/core/src/medley/seed.rs \
    && npm run team:prepare \
    && rm -rf bangdream-optimize-portTsugu/.git

# Older revisions have no WASM plugin. Build it from source when present.
FROM rust:1-bookworm AS wasm-build
WORKDIR /plugin
COPY --from=source /app/tsugu-wasm-plugin/ ./
RUN mkdir -p /runtime/dist && if [ -f Cargo.toml ]; then \
      rustup target add wasm32-unknown-unknown && \
      RUSTFLAGS="-C target-feature=+simd128,+bulk-memory" \
        cargo build --locked --release --target wasm32-unknown-unknown && \
      cp package.json index.js /runtime/ && \
      cp target/wasm32-unknown-unknown/release/tsugu_wasm_plugin.wasm /runtime/dist/; \
    fi

FROM node:22-bookworm-slim AS backend-build
WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       build-essential cmake python3 pkg-config libfontconfig1-dev \
    && rm -rf /var/lib/apt/lists/*
COPY --from=source /app/ ./
RUN npm ci \
    && npm run build \
    && npm prune --omit=dev

FROM node:22-bookworm-slim AS backend
WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates fontconfig libfontconfig1 libfreetype6 \
       libstdc++6 libgcc-s1 fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*
ENV NODE_ENV=production \
    BACKEND_PORT=3000 \
    LOCAL_DB=true \
    UV_THREADPOOL_SIZE=4
COPY --from=wasm-build --chown=node:node /runtime/ ./tsugu-wasm-plugin/
RUN if [ -f tsugu-wasm-plugin/index.js ]; then \
      node -e "if (!require('./tsugu-wasm-plugin').isWasmAvailable()) throw Error('WASM initialization failed')"; \
    fi
COPY --from=backend-build --chown=node:node /app/node_modules ./node_modules
COPY --from=backend-build --chown=node:node /app/dist ./dist
COPY --from=backend-build --chown=node:node /app/package.json ./package.json
COPY --from=source --chown=node:node /app/assets ./assets
COPY --from=source --chown=node:node /app/config ./config
COPY --from=source --chown=node:node /app/947.jpeg /app/all.6.json ./
RUN mkdir -p cache data/event-settlements logs \
    && chown -R node:node /app/cache /app/data /app/logs
USER node
EXPOSE 3000 3001
HEALTHCHECK --interval=15s --timeout=5s --start-period=90s --retries=3 \
    CMD node -e "const net=require('node:net');const s=net.connect({host:'127.0.0.1',port:Number(process.env.BACKEND_PORT||3000)});s.once('connect',()=>{s.end();process.exit(0)});s.once('error',()=>process.exit(1));s.setTimeout(4000,()=>process.exit(1))"
CMD ["node", "-r", "dotenv/config", "dist/boot.js"]

FROM rust:1-bookworm AS team-server-build
WORKDIR /app
COPY --from=source /app/bangdream-optimize-portTsugu ./bangdream-optimize-portTsugu
COPY --from=source /app/team-server ./team-server
RUN cargo build --locked --release --manifest-path team-server/Cargo.toml

FROM debian:bookworm-slim AS team-server
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl libgcc-s1 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --no-create-home app
COPY --from=team-server-build --chown=app:app \
    /app/team-server/target/release/tsugu-team-server \
    /usr/local/bin/tsugu-team-server
ENV TEAM_SERVER_BIND=0.0.0.0:3100 \
    TEAM_SERVER_CONCURRENCY=1
USER app
EXPOSE 3100
HEALTHCHECK --interval=10s --timeout=3s --start-period=30s --retries=3 \
    CMD curl -fsS http://127.0.0.1:3100/health >/dev/null || exit 1
ENTRYPOINT ["/usr/local/bin/tsugu-team-server"]
