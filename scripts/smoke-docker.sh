#!/usr/bin/env bash
set -euo pipefail
image="${1:?usage: smoke-docker.sh IMAGE}"
suffix="$$"
network="tsugu-smoke-$suffix"
mongo="tsugu-mongo-$suffix"
backend="tsugu-backend-$suffix"
cleanup() {
    rc=$?
    if [ "$rc" -ne 0 ]; then
        docker logs --tail=200 "$backend" 2>&1 || true
        docker logs --tail=50 "$mongo" 2>&1 || true
    fi
    docker rm -fv "$backend" "$mongo" >/dev/null 2>&1 || true
    docker network rm "$network" >/dev/null 2>&1 || true
}
trap cleanup EXIT
docker network create "$network" >/dev/null
docker run -d --name "$mongo" --network "$network" mongo:7 >/dev/null
mongo_ready=false
for i in $(seq 1 60); do
    if docker exec "$mongo" mongosh --quiet --eval 'quit(db.adminCommand({ping:1}).ok === 1 ? 0 : 1)' >/dev/null 2>&1; then
        mongo_ready=true
        break
    fi
    sleep 2
done
test "$mongo_ready" = true
docker run -d --name "$backend" --network "$network" \
    -e "MONGODB_URI=mongodb://$mongo:27017" \
    -e LOCAL_DB=true -e ARTICLE=true -e USE_BANDORISTATION=false \
    -e SKIA_CANVAS_THREADS=2 "$image" >/dev/null
healthy=false
for i in $(seq 1 90); do
    test "$(docker inspect -f '{{.State.Running}}' "$backend")" = true
    if [ "$(docker inspect -f '{{.State.Health.Status}}' "$backend")" = healthy ]; then
        healthy=true
        break
    fi
    sleep 2
done
test "$healthy" = true
docker exec "$backend" node -e '
(async () => {
    const base = "http://127.0.0.1:3000";
    const options = {method:"POST",headers:{"content-type":"application/json"},body:JSON.stringify({platform:"ci",userId:"smoke-test"})};
    for(let i=0;i<2;i++){
        const r=await fetch(base+"/user/getUserData",{...options,signal:AbortSignal.timeout(15000)});
        const data=await r.json();
        if(!r.ok || data.status!=="success" || data.data.userId!=="smoke-test") throw Error(JSON.stringify(data));
    }
    const r=await fetch(base+"/station/queryAllRoom",{signal:AbortSignal.timeout(10000)});
    const data=await r.json();
    if(!r.ok || data.status!=="success" || !Array.isArray(data.data)) throw Error(JSON.stringify(data));
})().catch(e=>{console.error(e);process.exit(1)})'
for i in $(seq 1 3); do
    sleep 5
    test "$(docker inspect -f '{{.State.Running}} {{.State.Health.Status}}' "$backend")" = "true healthy"
    docker exec "$backend" node -e "fetch('http://127.0.0.1:3000/healthz',{signal:AbortSignal.timeout(4000)}).then(r=>{if(!r.ok)process.exit(1)}).catch(()=>process.exit(1))"
done
logs="$(docker logs "$backend" 2>&1)"
if grep -E 'GlobalPoolAlreadyInitialized|panic in a function that cannot unwind|\[UNCAUGHT EXCEPTION\]' <<< "$logs"; then
    exit 1
fi
echo "Full Docker startup, health and MongoDB route smoke test: PASS"
