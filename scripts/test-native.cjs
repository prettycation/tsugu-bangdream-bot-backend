const assert = require('node:assert/strict');
const { Worker, isMainThread, workerData } = require('node:worker_threads');
const path = require('node:path');
if (isMainThread) {
    const dir = path.resolve(process.argv[2] || path.join(__dirname, '../src/teamBuilder/lib'));
    async function test() {
        for (const mode of ['auto', 'sse41']) {
            await new Promise((resolve, reject) => {
                const worker = new Worker(__filename, {
                    workerData: { dir, mode },
                    resourceLimits: { stackSizeMb: 16 }
                });
                worker.on('error', reject);
                worker.on('exit', code => code === 0 ? resolve() : reject(new Error(`Test worker exited: ${code}`)));
            });
        }
    }
    test().catch(err => { console.error(err); process.exitCode = 1; });
} else {
    const { dir, mode } = workerData;
    const bridge = require(path.join(dir, 'calc_bridge.node'));
    const lib = bridge.load(dir, mode);
    assert.ok(['avx2', 'sse41'].includes(lib.variant));
    if (mode === 'sse41') assert.equal(lib.variant, 'sse41');
    console.log(`Testing native library: ${dir} (${mode} -> ${lib.variant})`);
    let seed = 12345;
    const rand = n => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) % n);
    for (let t = 0; t < 100; t++) {
        const n = 3 + rand(22);
        const masks = Int32Array.from({length:n}, () => {
            let mask = 0;
            while (mask.toString(2).replace(/0/g, '').length < 5) mask |= 1 << rand(30);
            return mask;
        });
        const scores = Int32Array.from({length:n*3}, () => 1 + rand(1000));
        const initial = t % 4 === 0 ? 3000 : 0;
        let best = initial;
        for (let i=0;i<n;i++) for (let j=0;j<n;j++) for (let k=0;k<n;k++)
            if (!(masks[i]&masks[j]) && !(masks[i]&masks[k]) && !(masks[j]&masks[k]))
                best = Math.max(best, scores[i*3] + scores[j*3+1] + scores[k*3+2]);
        for (const fn of ['calc','calc1']) {
            const plan = new Int32Array([-1,-1,-1]);
            assert.equal(lib[fn](n, initial, masks, scores, plan), best);
            if (best === initial) assert.deepEqual([...plan], [-1,-1,-1]);
            else {
                const [i,j,k] = plan;
                assert.ok(i>=0 && j>=0 && k>=0 && i<n && j<n && k<n);
                assert.equal((masks[i]&masks[j])|(masks[i]&masks[k])|(masks[j]&masks[k]),0);
                assert.equal(scores[i*3] + scores[j*3+1] + scores[k*3+2],best);
            }
        }
    }
    const plan = new Int32Array([-1,-1,-1]);
    assert.equal(lib.calc(0,9,new Int32Array(),new Int32Array(),plan),9);
    assert.throws(() => lib.calc(1,0,new Int32Array(),new Int32Array(3),plan));
    assert.throws(() => lib.calc(1,0,new Int32Array([1]),new Int32Array(3),plan));
    assert.equal(lib.calc2(3,1000,new Int32Array([31,992,31744]),new Int32Array(9),plan),1000);
    const scores = new Int32Array([100,1,1,1,200,1,1,1,300]);
    assert.equal(lib.calc2(3,0,new Int32Array([31,992,31744]),scores,plan),600);
    assert.deepEqual([...plan],[0,1,2]);
    assert.throws(() => bridge.load(dir, 'invalid'));
    console.log('100 cases x calc/calc1 plus calc2 positive and threshold, zero and invalid input: PASS');
}
