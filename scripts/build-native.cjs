const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
if (process.arch !== 'x64' || !['linux', 'win32'].includes(process.platform)) {
    throw new Error('Native build requires Windows/Linux x86-64');
}
const dir = path.resolve(__dirname, '../src/teamBuilder');
const run = (cmd, args, shell = false) => {
    const result = spawnSync(cmd, args, { cwd: dir, stdio: 'inherit', shell });
    if (result.error) throw result.error;
    if (result.status !== 0) process.exit(result.status || 1);
};
const config = ['-S', '.', '-B', 'build-calc', '-DCMAKE_BUILD_TYPE=Release'];
if (process.platform === 'win32') config.push('-G', 'Visual Studio 17 2022', '-A', 'x64');
run('cmake', config);
run('cmake', ['--build', 'build-calc', '--config', 'Release']);
if (process.env.npm_config_node_gyp && fs.existsSync(process.env.npm_config_node_gyp)) {
    run(process.execPath, [process.env.npm_config_node_gyp, 'rebuild']);
} else {
    run('node-gyp', ['rebuild'], process.platform === 'win32');
}
fs.copyFileSync(path.join(dir, 'build/Release/calc_bridge.node'), path.join(dir, 'lib/calc_bridge.node'));
console.log('TeamBuilder native library and bridge built');
