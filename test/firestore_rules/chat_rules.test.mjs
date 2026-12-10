
import assert from 'node:assert/strict';
import { before, after, beforeEach, test } from 'node:test';
import { readFileSync } from 'node:fs';

import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';

import {
  collection,
  doc,
  setDoc,
  updateDoc,
  deleteDoc,
  getDocFromServer,
  getDocsFromServer,
  writeBatch,
  query,
  orderBy,
  documentId,
  serverTimestamp,
  Timestamp,
  disableNetwork,
  enableNetwork,
  onSnapshot,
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

  // Seed fictional test data in the local emulator.
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const now = Timestamp.now();

    await setDoc(doc(db, 'courses', 'cv'), {
      code: 'CSC 8830',
      name: 'Computer Vision',
      semester: 'Fall 2026',
    });

    await setDoc(doc(db, 'groups', 'g1'), {
      courseId: 'cv',
      name: 'Demo Group',
      capacity: 5,
      memberCount: 2,
      membershipVersion: 1,
      createdAt: now,
    });

    await setDoc(
      doc(db, 'groups', 'g1', 'private', 'details'),
      {
        ownerId: 'owner',
        description: 'Private study group',
      },
    );

    await setDoc(
      doc(db, 'groups', 'g1', 'members', 'owner'),
      {
        role: 'owner',
        joinedAt: now,
      },
    );

    await setDoc(
      doc(db, 'groups', 'g1', 'members', 'student'),
      {
        role: 'member',
        joinedAt: now,
      },
    );
  });
});

function userDb(uid) {
  return env.authenticatedContext(uid).firestore();
}

function messageRef(db, id = 'm1') {
  return doc(db, 'groups', 'g1', 'messages', id);
}

function messagesRef(db) {
  return collection(db, 'groups', 'g1', 'messages');
}

function messageData(uid, text = 'Hello everyone!') {
  return {
    senderId: uid,
    text,
    createdAt: serverTimestamp(),
    clientCreatedAt: Timestamp.now(),
    isDeleted: false,
    deletedAt: null,
  };
}

async function sendMessage(
  db,
  uid,
  id = 'm1',
  text = 'Hello everyone!',
) {
  await setDoc(
    messageRef(db, id),
    messageData(uid, text),
  );
}

function deleteMessage(db, id = 'm1') {
  return updateDoc(messageRef(db, id), {
    text: '',
    isDeleted: true,
    deletedAt: serverTimestamp(),
  });
}

// Remove the ordinary student using the same atomic
// membership operation implemented in Course Groups.
async function removeStudent() {
  const owner = userDb('owner');

  const groupRef = doc(owner, 'groups', 'g1');
  const group = (await getDocFromServer(groupRef)).data();

  const nextVersion = group.membershipVersion + 1;

  const batch = writeBatch(owner);

  batch.delete(
    doc(owner, 'groups', 'g1', 'members', 'student'),
  );

  batch.update(groupRef, {
    memberCount: group.memberCount - 1,
    membershipVersion: nextVersion,
  });

  batch.set(
    doc(
      owner,
      'groups',
      'g1',
      'membershipOps',
      'current',
    ),
    {
      targetUid: 'student',
      action: 'remove',
      version: nextVersion,
    },
  );

  await batch.commit();
}

// Observe an actual local pending write.
function waitForPending(ref) {
  return new Promise((resolve, reject) => {
    let unsubscribe = () => {};

    const timer = setTimeout(() => {
      unsubscribe();

      reject(
        new Error('Pending write was not observed'),
      );
    }, 8000);

    unsubscribe = onSnapshot(
      ref,
      { includeMetadataChanges: true },
      (snapshot) => {
        if (snapshot.metadata.hasPendingWrites) {
          clearTimeout(timer);
          unsubscribe();
          resolve(snapshot);
        }
      },
      (error) => {
        clearTimeout(timer);
        unsubscribe();
        reject(error);
      },
    );
  });
}

// Test 1
test('Group members can send and read messages', async () => {
  const student = userDb('student');
  const owner = userDb('owner');

  await assertSucceeds(
    sendMessage(student, 'student'),
  );

  const result = await assertSucceeds(
    getDocFromServer(messageRef(owner)),
  );

  assert.equal(
    result.data().text,
    'Hello everyone!',
  );

  assert.equal(
    result.data().senderId,
    'student',
  );

  const messages = await assertSucceeds(
    getDocsFromServer(messagesRef(owner)),
  );

  assert.equal(messages.size, 1);
});

// Test 2
test('Nonmember cannot read or send messages', async () => {
  await sendMessage(userDb('owner'), 'owner');

  const outsider = userDb('outsider');

  await assertFails(
    getDocFromServer(messageRef(outsider)),
  );

  await assertFails(
    getDocsFromServer(messagesRef(outsider)),
  );

  await assertFails(
    sendMessage(outsider, 'outsider', 'm2'),
  );
});

// Test 3
test('Unauthenticated user cannot access chat', async () => {
  await sendMessage(userDb('owner'), 'owner');

  const db = env.unauthenticatedContext().firestore();

  await assertFails(
    getDocFromServer(messageRef(db)),
  );

  await assertFails(
    getDocsFromServer(messagesRef(db)),
  );

  await assertFails(
    sendMessage(db, 'unknown', 'm2'),
  );
});

// Test 4
test('Member cannot impersonate another sender', async () => {
  const student = userDb('student');

  await assertFails(
    sendMessage(student, 'owner'),
  );
});

// Test 5
test('Invalid and oversized messages are rejected', async () => {
  const student = userDb('student');

  await assertFails(
    sendMessage(student, 'student', 'm1', ''),
  );

  await assertFails(
    sendMessage(student, 'student', 'm2', '   '),
  );

  await assertFails(
    sendMessage(
      student,
      'student',
      'm3',
      'A'.repeat(1001),
    ),
  );
});

// Test 6
test('Forged timestamps and extra fields are rejected', async () => {
  const student = userDb('student');

  await assertFails(
    setDoc(messageRef(student), {
      ...messageData('student'),
      createdAt: Timestamp.fromMillis(0),
    }),
  );

  await assertFails(
    setDoc(messageRef(student), {
      ...messageData('student'),
      admin: true,
    }),
  );
});

// Test 7
test('Messages with equal timestamps have stable ordering', async () => {
  const fixedTime = Timestamp.fromMillis(100000);

  // Seed identical timestamps to test the tie-breaker.
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();

    for (const id of ['a', 'b']) {
      await setDoc(messageRef(db, id), {
        ...messageData('student'),
        createdAt: fixedTime,
        clientCreatedAt: fixedTime,
      });
    }
  });

  const student = userDb('student');

  const result = await getDocsFromServer(
    query(
      messagesRef(student),
      orderBy('createdAt', 'desc'),
      orderBy(documentId(), 'desc'),
    ),
  );

  assert.deepEqual(
    result.docs.map((message) => message.id),
    ['b', 'a'],
  );
});

// Test 8
test('Sender can soft-delete their own message', async () => {
  const student = userDb('student');
  const owner = userDb('owner');

  await sendMessage(student, 'student');

  const original = (
    await getDocFromServer(messageRef(owner))
  ).data();

  await assertSucceeds(deleteMessage(student));

  const deleted = (
    await getDocFromServer(messageRef(owner))
  ).data();

  assert.equal(deleted.text, '');
  assert.equal(deleted.isDeleted, true);
  assert.ok(deleted.deletedAt);

  assert.ok(
    deleted.createdAt.isEqual(original.createdAt),
  );

  assert.equal(
    deleted.senderId,
    original.senderId,
  );
});

// Test 9
test('Owner cannot delete another user message', async () => {
  const student = userDb('student');
  const owner = userDb('owner');

  await sendMessage(student, 'student');

  await assertFails(
    deleteMessage(owner),
  );
});

// Test 10
test('Editing, hard deletion and restoration are denied', async () => {
  const student = userDb('student');

  await sendMessage(student, 'student');

  await assertFails(
    updateDoc(messageRef(student), {
      text: 'Edited message',
    }),
  );

  await assertFails(
    deleteDoc(messageRef(student)),
  );

  await deleteMessage(student);

  await assertFails(
    updateDoc(messageRef(student), {
      text: 'Restored content',
      isDeleted: false,
      deletedAt: null,
    }),
  );
});

// Test 11
test('Existing message ID cannot be overwritten', async () => {
  const student = userDb('student');

  await sendMessage(student, 'student');

  await assertFails(
    sendMessage(
      student,
      'student',
      'm1',
      'Duplicate request',
    ),
  );

  const result = await getDocsFromServer(
    messagesRef(student),
  );

  assert.equal(result.size, 1);
});

// Test 12
test('Removed member loses chat access', async () => {
  const student = userDb('student');

  await sendMessage(student, 'student');

  await removeStudent();

  await assertFails(
    getDocFromServer(messageRef(student)),
  );

  await assertFails(
    getDocsFromServer(messagesRef(student)),
  );

  await assertFails(
    sendMessage(student, 'student', 'm2'),
  );

  await assertFails(
    deleteMessage(student),
  );
});

// Test 13
test('Offline message remains pending then synchronizes', async () => {
  const student = userDb('student');
  const owner = userDb('owner');

  await disableNetwork(student);

  const ref = messageRef(student);

  // Handle completion separately from local pending state.
  const completion = setDoc(
    ref,
    messageData('student'),
  ).then(
    () => ({ success: true }),
    (error) => ({ success: false, error }),
  );

  try {
    const pending = await waitForPending(ref);

    assert.equal(
      pending.metadata.hasPendingWrites,
      true,
    );

    // The offline write has not reached the server.
    const remote = await getDocFromServer(
      messageRef(owner),
    );

    assert.equal(remote.exists(), false);
  } finally {
    await enableNetwork(student);
  }

  const result = await completion;

  assert.equal(result.success, true);

  const confirmed = await getDocFromServer(
    messageRef(owner),
  );

  assert.equal(confirmed.exists(), true);
  assert.equal(
    confirmed.data().text,
    'Hello everyone!',
  );
});

// Test 14
test('Offline queued message fails after membership removal', async () => {
  const student = userDb('student');
  const owner = userDb('owner');

  await disableNetwork(student);

  const ref = messageRef(student);

  const completion = setDoc(
    ref,
    messageData('student'),
  ).then(
    () => ({ success: true }),
    (error) => ({ success: false, error }),
  );

  try {
    const pending = await waitForPending(ref);

    assert.equal(
      pending.metadata.hasPendingWrites,
      true,
    );

    // Owner removes the student while the student's
    // Firestore connection is offline.
    await removeStudent();
  } finally {
    await enableNetwork(student);
  }

  const result = await completion;

  assert.equal(result.success, false);
  assert.equal(
    result.error.code,
    'permission-denied',
  );

  const remote = await getDocFromServer(
    messageRef(owner),
  );

  assert.equal(remote.exists(), false);
});
