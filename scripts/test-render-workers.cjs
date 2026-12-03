const assert = require('node:assert/strict');
const { Worker, isMainThread, parentPort } = require('node:worker_threads');
const signature = Buffer.from([137,80,78,71,13,10,26,10]);

async function render() {
    const { Canvas } = require('skia-canvas');
    const canvas = new Canvas(32, 32);
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#123456';
    ctx.fillRect(0, 0, 32, 32);
    const png = await canvas.toBuffer('png');
    assert.ok(png.subarray(0, 8).equals(signature));
    assert.ok(png.length > 8);
}

function runWorker() {
    return new Promise((resolve, reject) => {
        const worker = new Worker(__filename);
        let rendered = false;
        worker.on('message', value => { rendered = value === 'rendered'; });
        worker.on('error', reject);
        worker.on('exit', code => {
            if (code === 0 && rendered) resolve();
            else reject(new Error('Render worker failed: ' + code));
        });
    });
}

async function main() {
    if (isMainThread) {
        process.env.SKIA_CANVAS_THREADS = '2';
        require('../dist/runtimeEnv');
        assert.equal(process.env.SKIA_CANVAS_THREADS, '');
        await render();
        await Promise.all([runWorker(), runWorker()]);
        await render();
        console.log('Skia main thread + two workers: PNG rendering PASS');
    } else {
        assert.equal(process.env.SKIA_CANVAS_THREADS, '');
        await render();
        parentPort.postMessage('rendered');
    }
}
main().catch(err => { console.error(err); process.exitCode = 1; });
