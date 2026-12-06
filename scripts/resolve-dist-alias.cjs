const path = require('node:path');

function resolveDistAlias(dist, importer, name) {
    // Resolve the file first, including Node's file-before-directory rule.
    // A bare path can collapse to "" when a module and its sibling directory
    // share a name (e.g. components/list.js and components/list/time.js).
    let target;
    try {
        target = require.resolve(path.resolve(dist, name));
    } catch (err) {
        throw new Error(`Unresolved alias @/${name} in ${importer}`, { cause: err });
    }
    const within = path.relative(dist, target);
    if (within === '..' || within.startsWith('..' + path.sep) || path.isAbsolute(within)) {
        throw new Error(`Alias @/${name} resolves outside dist: ${target}`);
    }
    let rel = path.relative(path.dirname(importer), target).split(path.sep).join('/');
    if (!rel.startsWith('./') && !rel.startsWith('../')) rel = './' + rel;
    return rel;
}
module.exports = { resolveDistAlias };
