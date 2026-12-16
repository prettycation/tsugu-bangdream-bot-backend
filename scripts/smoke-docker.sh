#!/usr/bin/env bash
set -euo pipefail

backend_image="${1:?usage: smoke-docker.sh BACKEND_IMAGE TEAM_SERVER_IMAGE}"
team_image="${2:?usage: smoke-docker.sh BACKEND_IMAGE TEAM_SERVER_IMAGE}"
predict_image="${3:?missing predict image}"
suffix="$$"
predict="tsugu-predict-${suffix}"
network="tsugu-smoke-${suffix}"
mongo="tsugu-mongo-${suffix}"
team="tsugu-team-server-${suffix}"
backend="tsugu-backend-${suffix}"
team_token="$(openssl rand -hex 32)"
team_host_port=""

cleanup() {
    status=$?
    if [ "$status" -ne 0 ]; then
        docker logs --tail=200 "$backend" 2>&1 || true
        docker logs --tail=200 "$team" 2>&1 || true
        docker logs --tail=80 "$predict" 2>&1 || true
        docker logs --tail=80 "$mongo" 2>&1 || true
    fi
    docker rm -fv "$predict" "$backend" "$team" "$mongo" >/dev/null 2>&1 || true
    docker network rm "$network" >/dev/null 2>&1 || true
    exit "$status"
}
trap cleanup EXIT

docker network create "$network" >/dev/null
docker run -d --name "$predict" --network "$network" --network-alias predict \
    "$predict_image" python server.py --offline >/dev/null
docker run -d --name "$mongo" --network "$network" --network-alias mongo mongo:7 >/dev/null

mongo_ready=false
for _ in $(seq 1 60); do
    if docker exec "$mongo" mongosh --quiet --eval \
        'quit(db.adminCommand({ping:1}).ok === 1 ? 0 : 1)' >/dev/null 2>&1; then
        mongo_ready=true
        break
    fi
    sleep 2
done
test "$mongo_ready" = true

docker run -d --name "$team" --network "$network" \
    --network-alias team-server \
    -p 127.0.0.1::3100 \
    -e TEAM_SERVER_BIND=0.0.0.0:3100 \
    -e TEAM_SERVER_CONCURRENCY=1 \
    -e "TEAM_SERVER_TOKEN=$team_token" \
    "$team_image" >/dev/null

team_ready=false
for _ in $(seq 1 30); do
    if docker exec "$team" curl -fsS http://127.0.0.1:3100/health >/dev/null 2>&1; then
        team_ready=true
        break
    fi
    sleep 2
done
test "$team_ready" = true

mapping="$(docker port "$team" 3100/tcp | head -n 1)"
team_host_port="${mapping##*:}"
TEAM_SERVER_URL="http://127.0.0.1:$team_host_port" \
TEAM_SERVER_TOKEN="$team_token" \
    node team-server/smoke.cjs

docker run -d --name "$backend" --network "$network" --network-alias backend \
    -e BACKEND_PORT=3000 \
    -e TSUGU_LEGACY_PORT=3001 \
    -e TSUGU_LEGACY_HOST=0.0.0.0 \
    -e LOCAL_DB=true \
    -e "MONGODB_URI=mongodb://$mongo:27017" \
    -e MONGODB_DATABASE_NAME=tsugu-smoke \
    -e TSUGU_PREDICT_URL=http://predict:8080 \
    -e "TEAM_SERVER_URL=http://team-server:3100" \
    -e "TEAM_SERVER_TOKEN=$team_token" \
    -e ARTICLE=true \
    -e USE_BANDORISTATION=false \
    -e UV_THREADPOOL_SIZE=4 \
    -e SKIA_CANVAS_THREADS=2 \
    "$backend_image" >/dev/null

backend_healthy=false
for _ in $(seq 1 90); do
    running="$(docker inspect -f '{{.State.Running}}' "$backend" 2>/dev/null || echo false)"
    test "$running" = true
    health="$(docker inspect -f '{{.State.Health.Status}}' "$backend" 2>/dev/null || echo starting)"
    if [ "$health" = healthy ]; then
        backend_healthy=true
        break
    fi
    sleep 2
done
test "$backend_healthy" = true

docker exec "$backend" node -e '
(async () => {
    const base = "http://127.0.0.1:3000";
    const body = JSON.stringify({ platform: "ci", userId: "docker-smoke" });
    let user;
    for (let i = 0; i < 30; i++) {
        const response = await fetch(base + "/user/getUserData", {
            method: "POST",
            headers: { "content-type": "application/json" },
            body,
            signal: AbortSignal.timeout(10000)
        });
        user = await response.json();
        if (response.ok && user.status === "success" && user.data.userId === "docker-smoke") break;
        await new Promise(resolve => setTimeout(resolve, 1000));
    }
    if (!user || user.status !== "success" || user.data.userId !== "docker-smoke") {
        throw new Error("MongoDB-backed user route failed: " + JSON.stringify(user));
    }
    const forecast = await fetch(process.env.TSUGU_PREDICT_URL + "/api/health", { signal: AbortSignal.timeout(5000) });
    const state = await forecast.json();
    if (!forecast.ok || !state.result || state.server !== 3 || !state.offline) throw new Error("Forecast API check failed");
    const rust = await fetch("http://team-server:3100/health", { signal: AbortSignal.timeout(5000) });
    const health = await rust.json();
    if (!rust.ok || health.status !== "ok") throw new Error("Backend cannot reach Rust Team Server");
})().catch(error => { console.error(error); process.exit(1); });
'

logs="$(docker logs "$backend" 2>&1)"
if grep -E 'GlobalPoolAlreadyInitialized|panic in a function that cannot unwind|\[UNCAUGHT EXCEPTION\]' <<< "$logs"; then
    exit 1
fi

echo "Docker images, Rust calculation, Node startup and MongoDB-backed API: PASS"
