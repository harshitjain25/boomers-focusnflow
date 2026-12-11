import { before, after, beforeEach, test } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, serverTimestamp } from 'firebase/firestore';

let env;
const projectId = 'demo-focusnflow';
const path = 'groups/timer-test/timers/focus';
const timer = (status, version, remainingSeconds = 60, durationSeconds = 60) => ({
  status, version, remainingSeconds, durationSeconds, updatedAt: serverTimestamp(),
});
const ref = uid => doc(env.authenticatedContext(uid).firestore(), path);

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: '127.0.0.1', port: 8080,
      rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});
after(async () => { await env?.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, 'groups/timer-test/members/owner'), { role: 'owner' });
    await setDoc(doc(db, 'groups/timer-test/members/member'), { role: 'member' });
  });
});

test('owner can start, pause, resume and reset; members read only', async () => {
  await assertSucceeds(setDoc(ref('owner'), timer('running', 1)));
  await assertSucceeds(getDoc(ref('member')));
  await assertFails(getDoc(ref('outsider')));
  await assertFails(setDoc(ref('member'), timer('idle', 2)));
  await assertSucceeds(setDoc(ref('owner'), timer('paused', 2)));
  await assertSucceeds(setDoc(ref('owner'), timer('running', 3)));
  await assertSucceeds(setDoc(ref('owner'), timer('idle', 4, 120, 120)));
});

test('rejects stale versions, invalid durations and fabricated timestamps', async () => {
  await assertSucceeds(setDoc(ref('owner'), timer('running', 1)));
  await assertFails(setDoc(ref('owner'), timer('idle', 1)));
  await assertFails(setDoc(ref('owner'), timer('idle', 2, 0, 0)));
  await assertFails(setDoc(ref('owner'), {...timer('idle', 2), updatedAt: null}));
  await assertFails(setDoc(ref('owner'), timer('paused', 2, 1)));
});
