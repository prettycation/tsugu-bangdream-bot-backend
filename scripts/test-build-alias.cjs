const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { resolveDistAlias } = require('./resolve-dist-alias.cjs');
const dist = fs.mkdtempSync(path.join(os.tmpdir(), 'tsugu-alias-'));
try {
    fs.mkdirSync(path.join(dist, 'components/list'), { recursive: true });
    fs.mkdirSync(path.join(dist, 'helpers'), { recursive: true });
    fs.writeFileSync(path.join(dist, 'components/list.js'), 'module.exports = 42');
    fs.writeFileSync(path.join(dist, 'components/list/time.js'), '');
    fs.writeFileSync(path.join(dist, 'helpers/index.js'), '');
    fs.writeFileSync(path.join(dist, 'helpers/preview.cjs'), '');
    const importer = path.join(dist, 'components/list/time.js');
    assert.equal(resolveDistAlias(dist, importer, 'components/list'), '../list.js');
    assert.equal(require(path.resolve(path.dirname(importer), resolveDistAlias(dist, importer, 'components/list'))), 42);
    assert.equal(resolveDistAlias(dist, importer, 'helpers'), '../../helpers/index.js');
    assert.equal(resolveDistAlias(dist, importer, 'helpers/preview.cjs'), '../../helpers/preview.cjs');
    assert.throws(() => resolveDistAlias(dist, importer, 'does-not-exist'), /Unresolved alias/);
    console.log('Compiled alias regression tests: PASS');
} finally {
    fs.rmSync(dist, { recursive: true, force: true });
}
