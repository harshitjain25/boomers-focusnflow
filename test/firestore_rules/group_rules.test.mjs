
import assert from 'node:assert/strict';
import { before, after, beforeEach, test } from 'node:test';
import { readFileSync } from 'node:fs';

import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';

import {
  doc,
  collection,
  query,
  where,
  getDocs,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  writeBatch,
  runTransaction,
  serverTimestamp,
} from 'firebase/firestore';

const projectId = 'demo-focusnflow';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules: readFileSync(
        new URL('../../firestore.rules', import.meta.url),
        'utf8',
      ),
    },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();

  // Seed fictional courses with security rules disabled.
  // This affects the local emulator only.
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();

    await setDoc(doc(db, 'courses', 'cv'), {
      code: 'CSC 8830',
      name: 'Computer Vision',
      semester: 'Fall 2026',
    });

    await setDoc(doc(db, 'courses', 'mad'), {
      code: 'MAD',
      name: 'Mobile Application Development',
      semester: 'Fall 2026',
    });
  });
});

function userDb(uid) {
  return env.authenticatedContext(uid).firestore();
}

function groupRef(db, groupId = 'g1') {
  return doc(db, 'groups', groupId);
}

function memberRef(db, uid, groupId = 'g1') {
  return doc(db, 'groups', groupId, 'members', uid);
}

function detailsRef(db, groupId = 'g1') {
  return doc(db, 'groups', groupId, 'private', 'details');
}

function operationRef(db, groupId = 'g1') {
  return doc(
    db, 'groups', groupId, 'membershipOps', 'current'
  );
}

// Create a valid group using an authenticated client.
async function createGroup(
  db,
  uid,
  capacity = 3,
  groupId = 'g1',
  courseId = 'cv',
) {
  const batch = writeBatch(db);

  batch.set(groupRef(db, groupId), {
    courseId,
    name: 'Demo Study Group',
    capacity,
    memberCount: 1,
    membershipVersion: 0,
    createdAt: serverTimestamp(),
  });

  batch.set(detailsRef(db, groupId), {
    ownerId: uid,
    description: 'Private demo group description',
  });

  batch.set(memberRef(db, uid, groupId), {
    role: 'owner',
    joinedAt: serverTimestamp(),
  });

  await batch.commit();
}

// Join using the same transaction design as Flutter.
async function joinGroup(db, uid, groupId = 'g1') {
  return runTransaction(db, async (tx) => {
    const ref = groupRef(db, groupId);
    const member = memberRef(db, uid, groupId);

    const group = await tx.get(ref);
    const membership = await tx.get(member);

    if (!group.exists()) {
      throw new Error('GROUP_NOT_FOUND');
    }

    if (membership.exists()) {
      return 'already-member';
    }

    const data = group.data();

    if (data.memberCount >= data.capacity) {
      throw new Error('GROUP_FULL');
    }

    const version = data.membershipVersion + 1;

    tx.set(member, {
      role: 'member',
      joinedAt: serverTimestamp(),
    });

    tx.update(ref, {
      memberCount: data.memberCount + 1,
      membershipVersion: version,
    });

    tx.set(operationRef(db, groupId), {
      targetUid: uid,
      action: 'join',
      version,
    });

    return 'joined';
  });
}

// Perform an atomic membership removal.
// The rules decide whether the actor is authorized.
async function removeMembership(db, uid, groupId = 'g1') {
  const ref = groupRef(db, groupId);
  const current = (await getDoc(ref)).data();
  const version = current.membershipVersion + 1;

  const batch = writeBatch(db);

  batch.delete(memberRef(db, uid, groupId));

  batch.update(ref, {
    memberCount: current.memberCount - 1,
    membershipVersion: version,
  });

  batch.set(operationRef(db, groupId), {
    targetUid: uid,
    action: 'remove',
    version,
  });

  await batch.commit();
}

// Test 1
test('Authenticated user can read courses', async () => {
  const db = userDb('student');

  const result = await assertSucceeds(
    getDocs(collection(db, 'courses'))
  );

  assert.equal(result.size, 2);
});

// Test 2
test('Unauthenticated user cannot read courses', async () => {
  const db = env.unauthenticatedContext().firestore();

  await assertFails(
    getDoc(doc(db, 'courses', 'cv'))
  );
});

// Test 3
test('Group creation includes exactly one owner', async () => {
  const db = userDb('owner');

  await assertSucceeds(createGroup(db, 'owner'));

  const group = await getDoc(groupRef(db));
  const member = await getDoc(memberRef(db, 'owner'));

  assert.equal(group.data().memberCount, 1);
  assert.equal(member.data().role, 'owner');
});

// Test 4
test('Incomplete group creation is rejected', async () => {
  const db = userDb('owner');

  await assertFails(setDoc(groupRef(db), {
    courseId: 'cv',
    name: 'Invalid Group',
    capacity: 3,
    memberCount: 1,
    membershipVersion: 0,
    createdAt: serverTimestamp(),
  }));
});

// Test 5
test('Course query returns only matching groups', async () => {
  const db = userDb('owner');

  await createGroup(db, 'owner', 3, 'g1', 'cv');
  await createGroup(db, 'owner', 3, 'g2', 'mad');

  const result = await assertSucceeds(
    getDocs(
      query(
        collection(db, 'groups'),
        where('courseId', '==', 'cv'),
      ),
    ),
  );

  assert.equal(result.size, 1);
  assert.equal(result.docs[0].id, 'g1');
});

// Test 6
test('Unauthenticated user cannot discover groups', async () => {
  await createGroup(userDb('owner'), 'owner');

  const db = env.unauthenticatedContext().firestore();

  await assertFails(
    getDocs(collection(db, 'groups'))
  );
});

// Test 7
test('Nonmember cannot read private group information', async () => {
  await createGroup(userDb('owner'), 'owner');

  const outsider = userDb('outsider');

  await assertSucceeds(getDoc(groupRef(outsider)));
  await assertFails(getDoc(detailsRef(outsider)));

  await assertFails(
    getDocs(collection(outsider, 'groups', 'g1', 'members'))
  );
});

// Test 8
test('Successful join grants private access', async () => {
  await createGroup(userDb('owner'), 'owner');

  const student = userDb('student');

  assert.equal(
    await assertSucceeds(joinGroup(student, 'student')),
    'joined',
  );

  await assertSucceeds(getDoc(detailsRef(student)));

  const group = await getDoc(groupRef(student));

  assert.equal(group.data().memberCount, 2);
});

// Test 9
test('Duplicate membership does not increase count', async () => {
  await createGroup(userDb('owner'), 'owner');

  const student = userDb('student');

  await joinGroup(student, 'student');

  assert.equal(
    await joinGroup(student, 'student'),
    'already-member',
  );

  const group = await getDoc(groupRef(student));

  assert.equal(group.data().memberCount, 2);
  assert.equal(group.data().membershipVersion, 1);
});

// Test 10
test('Full group rejects an additional member', async () => {
  await createGroup(userDb('owner'), 'owner', 2);

  await joinGroup(userDb('studentA'), 'studentA');

  await assert.rejects(
    joinGroup(userDb('studentB'), 'studentB'),
    /GROUP_FULL/,
  );
});

// Test 11
test('Concurrent requests for last seat allow only one join', async () => {
  const owner = userDb('owner');

  await createGroup(owner, 'owner', 2);

  const results = await Promise.allSettled([
    joinGroup(userDb('studentA'), 'studentA'),
    joinGroup(userDb('studentB'), 'studentB'),
  ]);

  const successful = results.filter(
    (r) => r.status === 'fulfilled'
      && r.value === 'joined',
  );

  const rejected = results.filter(
    (r) => r.status === 'rejected',
  );

  assert.equal(successful.length, 1);
  assert.equal(rejected.length, 1);

  const group = await getDoc(groupRef(owner));

  const members = await getDocs(
    collection(owner, 'groups', 'g1', 'members')
  );

  assert.equal(group.data().memberCount, 2);
  assert.equal(members.size, 2);
});

// Test 12
test('Direct count manipulation is denied', async () => {
  const owner = userDb('owner');

  await createGroup(owner, 'owner');

  await assertFails(updateDoc(groupRef(owner), {
    memberCount: 2,
    membershipVersion: 1,
  }));
});

// Test 13
test('Standalone membership creation is denied', async () => {
  await createGroup(userDb('owner'), 'owner');

  const student = userDb('student');

  await assertFails(
    setDoc(memberRef(student, 'student'), {
      role: 'member',
      joinedAt: serverTimestamp(),
    }),
  );
});

// Test 14
test('Member cannot promote themselves to owner', async () => {
  await createGroup(userDb('owner'), 'owner');

  const student = userDb('student');

  await joinGroup(student, 'student');

  await assertFails(
    updateDoc(memberRef(student, 'student'), {
      role: 'owner',
    }),
  );
});

// Test 15
test('Ordinary member cannot remove another member', async () => {
  await createGroup(userDb('owner'), 'owner', 4);

  const a = userDb('studentA');
  const b = userDb('studentB');

  await joinGroup(a, 'studentA');
  await joinGroup(b, 'studentB');

  await assertFails(
    removeMembership(a, 'studentB')
  );
});

// Test 16
test('Owner removes member and private access is revoked', async () => {
  const owner = userDb('owner');
  const student = userDb('student');

  await createGroup(owner, 'owner');

  await joinGroup(student, 'student');

  await assertSucceeds(
    removeMembership(owner, 'student')
  );

  await assertFails(getDoc(detailsRef(student)));

  const group = await getDoc(groupRef(owner));

  assert.equal(group.data().memberCount, 1);
});

// Test 17
test('Ordinary member can leave group', async () => {
  const owner = userDb('owner');
  const student = userDb('student');

  await createGroup(owner, 'owner');
  await joinGroup(student, 'student');

  await assertSucceeds(
    removeMembership(student, 'student')
  );

  const group = await getDoc(groupRef(owner));

  assert.equal(group.data().memberCount, 1);

  await assertFails(getDoc(detailsRef(student)));
});

// Test 18
test('Owner cannot delete their own membership directly', async () => {
  const owner = userDb('owner');

  await createGroup(owner, 'owner');

  await assertFails(
    deleteDoc(memberRef(owner, 'owner'))
  );
});

// Test 19
test('Direct overcapacity batch is rejected by security rules', async () => {
  const owner = userDb('owner');

  await createGroup(owner, 'owner', 2);

  await joinGroup(userDb('studentA'), 'studentA');

  const outsider = userDb('studentB');

  const group = (await getDoc(groupRef(outsider))).data();
  const version = group.membershipVersion + 1;

  const batch = writeBatch(outsider);

  batch.set(memberRef(outsider, 'studentB'), {
    role: 'member',
    joinedAt: serverTimestamp(),
  });

  batch.update(groupRef(outsider), {
    memberCount: 3,
    membershipVersion: version,
  });

  batch.set(operationRef(outsider), {
    targetUid: 'studentB',
    action: 'join',
    version,
  });

  await assertFails(batch.commit());
});

// Test 20
test('Internal operation record is not readable by clients', async () => {
  const owner = userDb('owner');
  const student = userDb('student');

  await createGroup(owner, 'owner');

  await joinGroup(student, 'student');

  await assertFails(getDoc(operationRef(owner)));
});
