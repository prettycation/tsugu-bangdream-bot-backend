import 'dotenv/config';

// skia-canvas 3.0.8 invokes Rayon build_global().unwrap() in each Node
// isolate when SKIA_CANVAS_THREADS is numeric. Workers share the pool.
// Run before any Canvas import or Worker creation. An empty value also
// prevents subsequent dotenv.config() calls from restoring a stale value.
if (process.env.SKIA_CANVAS_THREADS) {
    console.warn('[runtime] Ignoring SKIA_CANVAS_THREADS: unsafe with skia-canvas worker threads; using default Rayon pool.');
}
process.env.SKIA_CANVAS_THREADS = '';
