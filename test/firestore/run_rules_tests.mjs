import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { ownershipOnlyRules } from './ownership_only_rules.mjs';

const project = 'demo-pallijob-rules-test';
const root = new URL('../../', import.meta.url);
const mode = process.argv[2];
if (process.argv.length > 3 || (mode && !['--ownership-only', '--print-ownership-only'].includes(mode))) {
  throw new Error('Unknown rules test mode');
}

if (mode === '--print-ownership-only') {
  const currentRules = readFileSync(new URL('firestore.rules', root), 'utf8');
  process.stdout.write(ownershipOnlyRules(currentRules));
  process.exit(0);
}
for (const [target, host] of [
  ['demo-pallijob-dev', '127.0.0.1:8080'],
  ['demo-pallijob-rules-test', 'example.invalid:8187'],
  ['non-demo-project', '127.0.0.1:8187'],
]) {
  const guard = spawnSync(process.execPath, ['test/firestore/application_rules_test.mjs'], {
    cwd: root,
    env: { ...process.env, PALLIJOB_RULE_TEST_PROJECT: project,
      GCLOUD_PROJECT: target, FIRESTORE_EMULATOR_HOST: host },
    encoding: 'utf8',
  });
  if (guard.status !== 1 || !guard.stderr.includes('start the dedicated rules emulator')) {
    throw new Error('Rules runner did not reject an unsafe environment');
  }
}
console.log('PASS test runner rejects development, non-loopback, and non-demo targets');
const result = spawnSync('firebase', [
  'emulators:exec', '--config', 'firebase.test.json',
  '--only', 'firestore', '--project', project,
  'node test/firestore/application_rules_test.mjs',
], {
  cwd: root,
  env: { ...process.env, PALLIJOB_RULE_TEST_PROJECT: project,
    PALLIJOB_RULE_TEST_MODE: mode === '--ownership-only' ? 'ownership-only' : 'enforced' },
  stdio: 'inherit',
});

if (result.error) throw result.error;
process.exitCode = result.status ?? 1;
