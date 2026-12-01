import path from 'node:path';

type NativeCalc = (n: number, score: number, masks: Int32Array, scores: Int32Array, output: Int32Array) => number;
type NativeLibrary = { calc: NativeCalc; calc1: NativeCalc; calc2: NativeCalc; variant: 'avx2' | 'sse41' };

if (process.arch !== 'x64' || !['win32', 'linux'].includes(process.platform)) {
    throw new Error('TeamBuilder requires Windows/Linux x86-64 with SSSE3, SSE4.1 and POPCNT');
}
const dir = path.join(__dirname, 'lib');
const bridge = require(path.join(dir, 'calc_bridge.node')) as { load(directory: string, mode?: string): NativeLibrary };
export const lib = bridge.load(dir, process.env.TEAM_BUILDER_BACKEND || 'auto');
console.log(`[TeamBuilder] native backend: ${lib.variant}`);
