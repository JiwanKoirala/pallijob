import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';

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

const hash = createHash('sha256');
for (const name of ['flutter_bootstrap.js', 'main.dart.js']) {
  hash.update(readFileSync(new URL(name, output)));
}
const version = hash.digest('hex').slice(0, 24);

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
writeFileSync(new URL(`firebase.hosting.${environment}.local.json`, project),
  JSON.stringify({ hosting }, null, 2) + '\n');
console.log(`Built ${projects[environment]} Hosting release ${version} in ${publicDirectory}`);
