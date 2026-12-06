#!/usr/bin/env bash
# One-time, blob-pinned resolution; never automatically choose sides for
# new conflicts. The existing verify job tests the resulting merge bundle.
set -euo pipefail
test "$(git rev-parse MERGE_HEAD)" = 0dfb4a9d77bbb37ac9d917135bc13f174048931e
expected="$(printf '%s\n' .gitignore package.json src/WorkerPool.ts src/teamBuilder/dataPrepare.ts | LC_ALL=C sort)"
actual="$(git diff --name-only --diff-filter=U | LC_ALL=C sort)"
test "$actual" = "$expected"
check() {
    test "$(git rev-parse ":2:$1")" = "$2"
    test "$(git rev-parse ":3:$1")" = "$3"
}
check .gitignore e53d2b1c90f1b9871feba9a23fc4136f91e56e1b 84ad3e92120272b973b3066f93289dd10953096f
check package.json 94de4c195781be78e95ccae3039c703c7707e9ab 5013fb84065728de4285254a2b1a5c81bae87cb3
check src/WorkerPool.ts e7d34d4aa342b61179a2fde2dd36656b48113015 9c25e5fb33506a2305560db9e509a7a9b956741e
check src/teamBuilder/dataPrepare.ts b53a3ffb4f445fb645fc9949236e31343a5ab896 4a6cb471d9d05ddb3e6ee35285724182c4e6f15b
# Keep the reviewed cross-platform dependency set and build entry points.
git checkout --ours -- package.json
python3 - <<'PY'
from pathlib import Path
import subprocess

def stage(n, file):
    return subprocess.check_output(['git', 'show', f':{n}:{file}']).decode()

p = '.gitignore'
ours = stage(2, p)
theirs = stage(3, p)
missing = [line for line in theirs.splitlines() if line not in ours.splitlines()]
Path(p).write_text(ours.rstrip() + '\n\n' + '\n'.join(missing) + '\n')

p = 'src/WorkerPool.ts'
s = stage(3, p)
needle = '        concurrentTasksPerWorker: 4,'
assert s.count(needle) == 1
s = s.replace(needle, needle + '\n        resourceLimits: { stackSizeMb: 16 },')
Path(p).write_text(s)

# Keep upstream's lazy DB initialization and lazy native loading, but
# use the portable Node-API bridge instead of the Windows-only FFI DLL.
p = 'src/teamBuilder/dataPrepare.ts'
s = stage(3, p)
for line in ['import { Library } from "ffi-napi"', 'import * as fs from "fs"', 'import path from "path"', 'import { projectRoot } from "@/config"']:
    assert s.count(line) == 1
    s = s.replace(line + '\n', '')
start = s.index('let cachedLib: any = null;')
end = s.index('export function checkCard', start)
s = s[:start] + "function getCalcLib(): typeof import('./native').lib {\n    return require('./native').lib;\n}\n\n" + s[end:]
Path(p).write_text(s)
PY
# Align the alternative boot entry point with the same safe bootstrap.
test "$(git hash-object src/boot.ts)" = 21da5d30d8ca78da11990bb4bd9e516bb23136f0
cat > src/boot.ts <<'EOF'
process.env.UV_THREADPOOL_SIZE ||= '8';
require('./runtimeEnv');
require('./app');
EOF
git add -- .gitignore package.json src/WorkerPool.ts src/teamBuilder/dataPrepare.ts src/boot.ts
test -z "$(git diff --name-only --diff-filter=U)"
echo "Reviewed upstream conflicts resolved; candidate still requires full CI."
