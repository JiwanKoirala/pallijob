// Owner-run diagnostic for a dedicated, unverified staging Student account.
import { createReadStream, readFileSync } from 'node:fs';
import { createInterface } from 'node:readline/promises';
import { initializeApp, deleteApp } from 'firebase/app';
import { getAuth, signInWithEmailAndPassword } from 'firebase/auth';
import { doc, getDocFromServer, getFirestore, setDoc } from 'firebase/firestore';

const project = 'pallijob-staging-34849';
const [email] = process.argv.slice(2);
if (process.argv.length !== 3 || !email?.endsWith('@gmail.com') || process.stdin.isTTY ||
    !process.stdout.isTTY || process.env.FIRESTORE_EMULATOR_HOST ||
    process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  throw new Error('Use the interactive staging-only command in the security checklist.');
}

const source = readFileSync(new URL('../../lib/firebase_web_options.dart', import.meta.url), 'utf8');
const staging = source.match(/const stagingWebOptions = FirebaseOptions\(([\s\S]*?)\);/)?.[1] ?? '';
const options = Object.fromEntries([...staging.matchAll(/(\w+):\s*'([^']+)'/g)]
  .map(([, key, value]) => [key, value]));
if (options.projectId !== project || options.authDomain !== `${project}.firebaseapp.com` ||
    !options.appId?.startsWith('1:695219476600:web:') || !options.apiKey) {
  throw new Error('The staging registration could not be verified.');
}

const app = initializeApp(options);
const tty = createReadStream('/dev/tty');
const operator = createInterface({ input: tty, output: process.stdout });
const deadline = setTimeout(() => {
  console.log('Timed out. Inconclusive. Check only the synthetic CV for a late write.');
  process.exit(2);
}, 300_000);
const errorCode = (error) => typeof error?.code === 'string' &&
  /^[a-z/-]+$/.test(error.code) ? error.code : 'unclassified-error';

async function observe(label, operation) {
  try {
    const result = await operation();
    console.log(label, result);
    return result;
  } catch (error) {
    const code = errorCode(error);
    console.log(label, code);
    return code;
  }
}

try {
  const password = readFileSync(0, 'utf8').replace(/\n$/, '');
  const { user } = await signInWithEmailAndPassword(getAuth(app), email, password);
  const baseline = await user.getIdTokenResult();
  if (baseline.claims.email_verified !== false || baseline.signInProvider !== 'password') {
    throw new Error('Expected a genuinely unverified password session.');
  }
  const db = getFirestore(app);
  const profile = await getDocFromServer(doc(db, 'users', user.uid));
  if (profile.data()?.role !== 'student' ||
      !profile.data()?.fullName?.startsWith('PalliJob Session Test ')) {
    throw new Error('Expected a dedicated Student fixture with the documented name prefix.');
  }
  console.log('Fixture UID', user.uid, 'Original auth time', baseline.authTime);
  const cv = doc(db, 'users', user.uid, 'studentCv', 'current');
  const read = async () => (await getDocFromServer(cv)).exists() ? 'allowed (exists)' : 'allowed (missing document)';
  const write = async () => {
    await setDoc(cv, { schemaVersion: 1, summary: 'Synthetic previous-session probe' });
    return 'acknowledged';
  };
  const readBefore = await observe('Baseline protected read', read);
  const writeBefore = await observe('Baseline protected write', write);
  if (readBefore !== 'permission-denied' || writeBefore !== 'permission-denied') {
    throw new Error('Baseline did not establish both expected denials.');
  }
  if ((await operator.question('After the Google session saves its synthetic CV under the same UID, type CHECK: ')) !== 'CHECK') {
    throw new Error('Operator canceled or did not confirm the control.');
  }
  const afterRead = await observe('Old session read before explicit refresh', read);
  const afterWrite = await observe('Old session write before explicit refresh', write);
  const refresh = await observe('Forced refresh', async () => {
    const result = await user.getIdTokenResult(true);
    return `succeeded; verified=${result.claims.email_verified}; provider=${result.signInProvider}; authTime=${result.authTime}`;
  });
  const refreshedRead = await observe('Old session read after refresh attempt', read);
  const refreshedWrite = await observe('Old session write after refresh attempt', write);
  const denied = (result) => ['permission-denied', 'unauthenticated',
    'auth/user-token-expired', 'auth/invalid-user-token', 'auth/user-disabled', 'auth/user-not-found'].includes(result);
  if (![afterRead, afterWrite, refresh, refreshedRead, refreshedWrite].every(denied)) {
    console.log('Review required. An operation succeeded or the failure was inconclusive.');
    process.exitCode = 1;
  } else {
    console.log('Prior SDK session could not refresh, read or write the protected synthetic CV.');
  }
} catch (error) {
  console.log('Check incomplete.', errorCode(error));
  process.exitCode = 2;
} finally {
  operator.close();
  tty.destroy();
  clearTimeout(deadline);
  await deleteApp(app);
}
