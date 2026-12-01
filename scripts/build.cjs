const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const root = path.resolve(__dirname, '..');
const src = path.join(root, 'src');
const dist = path.join(root, 'dist');
fs.rmSync(dist, { recursive: true, force: true });
const result = spawnSync(process.execPath, [require.resolve('typescript/bin/tsc'), '-p', path.join(root, 'tsconfig.json')], { cwd: root, stdio: 'inherit' });
if (result.error) throw result.error;
if (result.status !== 0) process.exit(result.status || 1);
function walk(dir, visitor) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        if (entry.isDirectory() && ['build', 'build-calc', 'out', 'lib'].includes(entry.name)) continue;
        const file = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(file, visitor);
        else visitor(file);
    }
}
walk(src, file => {
    if (!file.endsWith('.cjs')) return;
    const target = path.join(dist, path.relative(src, file));
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.copyFileSync(file, target);
});
walk(dist, file => {
    if (!/\.[cm]?js$/.test(file)) return;
    let content = fs.readFileSync(file, 'utf8').replace(/(\brequire\(\s*['"])@\/([^'"]+)(['"]\s*\))/g, (_, prefix, name, suffix) => {
        let rel = path.relative(path.dirname(file), path.join(dist, name)).split(path.sep).join('/');
        if (!rel.startsWith('.')) rel = './' + rel;
        return prefix + rel + suffix;
    });
    content = content.replace(/^require\(['"](?:ts-node|tsconfig-paths)\/register['"]\);\s*$/gm, '');
    fs.writeFileSync(file, content);
});
const lib = path.join(dist, 'teamBuilder/lib');
fs.mkdirSync(lib, { recursive: true });
const ext = process.platform === 'win32' ? 'dll' : 'so';
for (const name of ['calc_bridge.node', `libcalc.${ext}`, `libcalc_legacy.${ext}`]) {
    fs.copyFileSync(path.join(src, 'teamBuilder/lib', name), path.join(lib, name));
}
