// Copies @smqr/core's source from smqr-api into vendor/smqr, then compiles it.
// Run after changing packages/smqr in smqr-api: npm run sync-smqr
// Source folder: $SMQR_CORE_DIR, or ../smqr-api/packages/smqr next to this repository.
import { cpSync, existsSync, rmSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const app = join(dirname(fileURLToPath(import.meta.url)), '..');
const core = resolve(process.env.SMQR_CORE_DIR ?? join(app, '../smqr-api/packages/smqr'));
const from = join(core, 'src');
const to = join(app, 'vendor/smqr/src');
if (!existsSync(join(from, 'index.ts'))) {
  console.error(`No @smqr/core source at ${from}. Clone smqr-api next to this repository, or set SMQR_CORE_DIR.`);
  process.exit(1);
}
rmSync(to, { recursive: true, force: true });
cpSync(from, to, { recursive: true });
console.log(`copied ${from} -> vendor/smqr/src`);
execFileSync('npx', ['tsc', '-p', 'vendor/smqr/tsconfig.json'], { cwd: app, stdio: 'inherit' });
console.log('compiled vendor/smqr/dist');
