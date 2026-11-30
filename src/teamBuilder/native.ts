import path from 'node:path';

type NativeCalc = (n: number, score: number, masks: Int32Array, scores: Int32Array, output: Int32Array) => number;
type NativeLibrary = { calc: NativeCalc; calc1: NativeCalc; calc2: NativeCalc };

if (process.arch !== 'x64' || !['win32', 'linux'].includes(process.platform)) {
    throw new Error('TeamBuilder requires Windows/Linux x86-64 with AVX2, BMI1, FMA and POPCNT');
}
const dir = path.join(__dirname, 'lib');
const filename = process.platform === 'win32' ? 'libcalc.dll' : 'libcalc.so';
const bridge = require(path.join(dir, 'calc_bridge.node')) as { load(filename: string): NativeLibrary };
export const lib = bridge.load(path.join(dir, filename));
