import { test, before, after, beforeEach } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';

let env;
before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-focusnflow',
    firestore: {
      host: '127.0.0.1', port: 8080,
      rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});
beforeEach(async () => env.clearFirestore());
after(async () => env?.cleanup());

test('only the owner can read or replace the current plan', async () => {
  const owner = env.authenticatedContext('planner-owner').firestore();
  const outsider = env.authenticatedContext('planner-outsider').firestore();
  const path = 'users/planner-owner/studyPlans/current';
  const data = {algorithm: 'bounded_search', blocks: [], unscheduled: []};
  await assertSucceeds(setDoc(doc(owner, path), data));
  await assertSucceeds(getDoc(doc(owner, path)));
  await assertFails(getDoc(doc(outsider, path)));
  await assertFails(setDoc(doc(outsider, path), data));
  await assertFails(setDoc(doc(owner, 'users/planner-owner/studyPlans/other'), data));
});
