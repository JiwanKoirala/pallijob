import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { copyFileSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';

const project = new URL('../', import.meta.url);
const [environment, ...extra] = process.argv.slice(2);
const projects = { staging: 'pallijob-staging-34849', production: 'pallijob-1' };
if (!Object.hasOwn(projects, environment) || extra.length) {
  throw new Error('Usage: node tool/build_hosting_web.mjs staging|production');
}
const publicDirectory = `build/web/${environment}`;
const output = new URL(`${publicDirectory}/`, project);

execFileSync(
  'flutter',
  ['build', 'web', '--release', '--no-web-resources-cdn',
    `--dart-define=PALLIJOB_ENV=${environment}`, `--output=${publicDirectory}`],
  { cwd: project, stdio: 'inherit' },
);

const worker = readFileSync(new URL('flutter_service_worker.js', output), 'utf8');
if (!worker.includes('registration.unregister()')) {
  throw new Error('Expected Flutter’s self-retiring service worker. Check the Flutter SDK before deploying.');
}

// Keep the legacy engine paths for clients still running the previous bootstrap.
const engineFiles = [
  'canvaskit.js', 'canvaskit.wasm',
  'chromium/canvaskit.js', 'chromium/canvaskit.wasm',
];
const engine = new URL('canvaskit/', output);
const engineHash = createHash('sha256');
for (const name of engineFiles) {
  engineHash.update(name);
  engineHash.update('\0');
  engineHash.update(createHash('sha256').update(readFileSync(new URL(name, engine))).digest());
}
const enginePath = engineHash.digest('hex').slice(0, 24);
const versionedEngine = new URL(`${enginePath}/`, engine);
mkdirSync(new URL('chromium/', versionedEngine), { recursive: true });
for (const name of engineFiles) {
  copyFileSync(new URL(name, engine), new URL(name, versionedEngine));
}
const bootstrapFile = new URL('flutter_bootstrap.js', output);
const bootstrap = readFileSync(bootstrapFile, 'utf8');
const enginePlaceholder = "'__PALLIJOB_CANVASKIT__'";
if (bootstrap.split(enginePlaceholder).length !== 2) {
  throw new Error('Expected exactly one CanvasKit placeholder in the Flutter bootstrap.');
}
// dart2js locates .part.js files next to the entrypoint. Pin the entrypoint
// and every part to the same release so a stale tab cannot mix their code.
const bundleFiles = readdirSync(output).filter(
  (name) => /^main\.dart\.js(?:_\d+\.part\.js)?$/.test(name),
).sort();
if (!bundleFiles.includes('main.dart.js') || bundleFiles.length < 2) {
  throw new Error('Expected the Dart entrypoint and deferred dashboard parts.');
}
const bundleHash = createHash('sha256');
for (const name of bundleFiles) {
  bundleHash.update(name);
  bundleHash.update(createHash('sha256').update(readFileSync(new URL(name, output))).digest());
}
const bundlePath = `bundles/${bundleHash.digest('hex').slice(0, 24)}/`;
const bundleDirectory = new URL(bundlePath, output);
rmSync(new URL('bundles/', output), { recursive: true, force: true });
mkdirSync(bundleDirectory, { recursive: true });
for (const name of bundleFiles) {
  renameSync(new URL(name, output), new URL(name, bundleDirectory));
}

const bundlePlaceholder = "'__PALLIJOB_BUNDLE__'";
if (bootstrap.split(bundlePlaceholder).length !== 2) {
  throw new Error('Expected exactly one bundle placeholder in the Flutter bootstrap.');
}
const releaseBootstrap = bootstrap
  .replace(enginePlaceholder, `'canvaskit/${enginePath}/'`)
  .replace(bundlePlaceholder, `'${bundlePath}'`);
writeFileSync(bootstrapFile, releaseBootstrap);
const version = createHash('sha256').update(releaseBootstrap).digest('hex').slice(0, 24);

const indexFile = new URL('index.html', output);
const index = readFileSync(indexFile, 'utf8');
const bootstrapSource = 'src="flutter_bootstrap.js"';
if (index.split(bootstrapSource).length !== 2) {
  throw new Error('Expected exactly one Flutter bootstrap script in build/web/index.html.');
}
writeFileSync(
  indexFile,
  index.replace(bootstrapSource, `src="flutter_bootstrap.js?v=${version}"`),
);
const { hosting } = JSON.parse(readFileSync(
  new URL('firebase.json', project), 'utf8',
));
hosting.public = publicDirectory;
if (environment === 'staging') {
  // Crawlers must be allowed to see the noindex header.
  hosting.headers.push({
    source: '**',
    headers: [{ key: 'X-Robots-Tag', value: 'noindex' }],
  });
  writeFileSync(new URL('robots.txt', output), 'User-agent: *\nAllow: /\n');
  rmSync(new URL('sitemap.xml', output));
}
writeFileSync(new URL(`firebase.hosting.${environment}.local.json`, project),
  JSON.stringify({ hosting }, null, 2) + '\n');
console.log(`Built ${projects[environment]} Hosting release ${version} in ${publicDirectory}`);
