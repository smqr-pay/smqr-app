#!/usr/bin/env node
/**
 * Captures real screenshots of the app from the iOS simulator, using the showcase in src/dev/Showcase.tsx.
 *
 * Needs: Metro running (make start) and a debug build installed on a booted simulator (make ios).
 * Run from this repository:  make screenshots   (or: node scripts/capture-screenshots.mjs)
 *
 * Writes full-size PNGs to docs/screenshots/raw (git-ignored), a 600px-wide PNG per screen to
 * docs/screenshots for the README, and a 720px-wide JPEG per screen to the website's public/screenshots.
 * The website is smqr-website next to this repository, or $SMQR_WEBSITE_DIR; it is skipped when absent.
 */
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const app = join(here, '..');
const FLAG = join(app, 'src/dev/showcase.flag.ts');
const BUNDLE_ID = 'ug.smqr.pay';
const DEVICE = process.env.SIM_DEVICE ?? 'booted';
const SETTLE_MS = Number(process.env.SETTLE_MS ?? 3500);

// Scene ids, in the order of SCENES in src/dev/Showcase.tsx.
const scenes = readFileSync(join(app, 'src/dev/Showcase.tsx'), 'utf8')
  .split('export const SCENES')[1].split('];')[0]
  .match(/^\s*\{ id: '[a-z-]+'/gm).map((s) => s.match(/'([a-z-]+)'/)[1]);
const DARK = new Set(['home', 'confirm-verified', 'merchant-home']);

const website = resolve(process.env.SMQR_WEBSITE_DIR ?? join(app, '../smqr-website'));
const out = { raw: join(app, 'docs/screenshots/raw'), readme: join(app, 'docs/screenshots'), web: existsSync(join(website, 'public')) ? join(website, 'public/screenshots') : null };
if (!out.web) console.log(`No website at ${website}: writing the README screenshots only.`);
Object.values(out).filter(Boolean).forEach((d) => mkdirSync(d, { recursive: true }));

const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const simctl = (...args) => execFileSync('xcrun', ['simctl', ...args], { stdio: ['ignore', 'pipe', 'inherit'] });

const originalFlag = readFileSync(FLAG, 'utf8');
const restore = () => writeFileSync(FLAG, originalFlag);
process.on('SIGINT', () => { restore(); process.exit(130); });

let index = 0;
const server = createServer((req, res) => {
  res.writeHead(200, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({ index }));
}).listen(8099);

try {
  writeFileSync(FLAG, originalFlag.replace('SHOWCASE = false', 'SHOWCASE = true'));
  simctl('status_bar', DEVICE, 'override', '--time', '9:41', '--batteryState', 'charged', '--batteryLevel', '100',
    '--cellularMode', 'active', '--cellularBars', '4', '--wifiBars', '3', '--operatorName', '');
  simctl('ui', DEVICE, 'appearance', 'light');
} catch (e) { restore(); server.close(); throw e; }
try { simctl('terminate', DEVICE, BUNDLE_ID); } catch { /* app was not running */ }

try {
  simctl('launch', DEVICE, BUNDLE_ID);
  console.log('Waiting for the showcase bundle to load...');
  await wait(12000);

  const shots = [...scenes.map((id) => ({ id, mode: 'light' })), ...scenes.filter((id) => DARK.has(id)).map((id) => ({ id, mode: 'dark' }))];
  let mode = 'light';
  for (const shot of shots) {
    if (shot.mode !== mode) { simctl('ui', DEVICE, 'appearance', shot.mode); mode = shot.mode; }
    index = scenes.indexOf(shot.id);
    await wait(SETTLE_MS);
    const name = shot.mode === 'dark' ? `${shot.id}-dark` : shot.id;
    const raw = join(out.raw, `${name}.png`);
    simctl('io', DEVICE, 'screenshot', '--type=png', raw);
    execFileSync('sips', ['--resampleWidth', '600', raw, '--out', join(out.readme, `${name}.png`)], { stdio: 'ignore' });
    if (out.web) execFileSync('sips', ['--resampleWidth', '720', '-s', 'format', 'jpeg', '-s', 'formatOptions', '82', raw, '--out', join(out.web, `${name}.jpg`)], { stdio: 'ignore' });
    console.log(`captured ${name}`);
  }
} finally {
  restore();
  try { simctl('ui', DEVICE, 'appearance', 'light'); simctl('status_bar', DEVICE, 'clear'); } catch { /* simulator gone */ }
  server.close();
}
console.log('Done. Showcase flag restored to false.');
