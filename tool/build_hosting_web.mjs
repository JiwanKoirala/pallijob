import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';

const project = new URL('../', import.meta.url);
const output = new URL('build/web/', project);

execFileSync(
  'flutter',
  ['build', 'web', '--release', '--no-web-resources-cdn'],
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
console.log(`Built PalliJob Hosting release ${version} in build/web`);
