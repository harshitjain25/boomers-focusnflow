
import assert from "node:assert/strict";

import {
  before,
  after,
  test,
} from "node:test";

import { createRequire } from "node:module";

import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from "@firebase/rules-unit-testing";

import {
  collection,
  doc,
  setDoc,
  updateDoc,
  deleteDoc,
  getDocFromServer,
  getDocsFromServer,
  serverTimestamp,
  Timestamp,
} from "firebase/firestore";

// Load Admin SDK from the existing Functions directory.
const require = createRequire(
  new URL(
    "../../functions_sessions/package.json",
    import.meta.url,
  ),
);

const {
  initializeApp,
  deleteApp,
} = require("firebase-admin/app");

const {
  getFirestore,
} = require("firebase-admin/firestore");

const {
  processSessionChange,
  notificationIdFor,
} = require("./session_notifications.js");

const projectId = "demo-focusnflow";

let env;
let adminApp;
let adminDb;

// ============================================
// Test initialization
// ============================================

before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error(
      "Run these tests through Firebase emulators:exec",
    );
  }

  env = await initializeTestEnvironment({
    projectId,

    firestore: {
      host: "127.0.0.1",
      port: 8080,
    },
  });

  await env.clearFirestore();

  adminApp = initializeApp(
    { projectId },
    "notification-integration-tests",
  );

  adminDb = getFirestore(adminApp);
});

after(async () => {
  await env?.cleanup();

  if (adminApp) {
    await deleteApp(adminApp);
  }
});

// ============================================
// Create isolated test groups
// ============================================

async function fixture(suffix, includeStudent = true) {
  const groupId = `notification_group_${suffix}`;

  const ownerId = `notification_owner_${suffix}`;

  const studentId = `notification_student_${suffix}`;

  const outsiderId = `notification_outsider_${suffix}`;

  const groupRef = adminDb
    .collection("groups")
    .doc(groupId);

  await groupRef.set({
    courseId: "demo_course",
    name: "Notification Test Group",

    capacity: 5,

    memberCount: includeStudent ? 2 : 1,

    membershipVersion: 1,

    createdAt: new Date(),
  });

  await groupRef.collection("members").doc(ownerId).set({
    role: "owner",
    joinedAt: new Date(),
  });

  if (includeStudent) {
    await groupRef
      .collection("members")
      .doc(studentId)
      .set({
        role: "member",
        joinedAt: new Date(),
      });
  }

  return {
    groupId,
    groupRef,

    ownerId,
    studentId,
    outsiderId,

    owner: env.authenticatedContext(ownerId).firestore(),

    student: env
      .authenticatedContext(studentId)
      .firestore(),

    outsider: env
      .authenticatedContext(outsiderId)
      .firestore(),
  };
}

// ============================================
// Polling helper for asynchronous triggers
// ============================================

async function waitFor(
  read,
  description,
  timeout = 30000,
) {
  const deadline = Date.now() + timeout;

  while (Date.now() < deadline) {
    const result = await read();

    if (result) return result;

    await new Promise((resolve) =>
      setTimeout(resolve, 200),
    );
  }

  throw new Error(
    `Timed out waiting for ${description}`,
  );
}

// ============================================
// Submit session requests
// ============================================

async function submit(
  db,
  groupId,
  actorId,
  action,
  {
    sessionId,
    expectedVersion = 1,
    title = "",
    startAt = null,
    endAt = null,
  } = {},
) {
  const ref = doc(
    collection(
      db,
      "groups",
      groupId,
      "sessionRequests",
    ),
  );

  await setDoc(ref, {
    actorId,
    action,

    sessionId: sessionId ?? ref.id,

    expectedVersion,

    title,
    startAt,
    endAt,

    status: "pending",

    requestedAt: serverTimestamp(),
  });

  const result = await waitFor(
    async () => {
      const snapshot = await getDocFromServer(ref);

      const data = snapshot.data();

      return data && data.status !== "pending"
        ? data
        : null;
    },
    `session request ${ref.id}`,
  );

  return {
    id: ref.id,
    result,
  };
}

function futureTime(hours = 48) {
  return Timestamp.fromMillis(
    Date.now() + hours * 60 * 60 * 1000,
  );
}

async function propose(f) {
  const startAt = futureTime();

  const endAt = Timestamp.fromMillis(
    startAt.toMillis() + 60 * 60 * 1000,
  );

  const request = await submit(
    f.owner,
    f.groupId,
    f.ownerId,
    "propose",
    {
      title: "Computer Vision Review",
      expectedVersion: 0,
      startAt,
      endAt,
    },
  );

  assert.equal(
    request.result.resultCode,
    "SESSION_CREATED",
  );

  return request.id;
}

async function accept(f, sessionId) {
  const request = await submit(
    f.student,
    f.groupId,
    f.studentId,
    "accept",
    {
      sessionId,
      expectedVersion: 1,
    },
  );

  assert.equal(
    request.result.resultCode,
    "SESSION_ACCEPTED",
  );
}

async function revise(f, sessionId) {
  const startAt = futureTime(72);

  const endAt = Timestamp.fromMillis(
    startAt.toMillis() + 60 * 60 * 1000,
  );

  const request = await submit(
    f.owner,
    f.groupId,
    f.ownerId,
    "revise",
    {
      sessionId,
      expectedVersion: 1,

      title: "Updated Computer Vision Review",

      startAt,
      endAt,
    },
  );

  assert.equal(
    request.result.resultCode,
    "SESSION_REVISED",
  );
}

// ============================================
// Notification inbox helpers
// ============================================

function inbox(db, groupId, userId) {
  return collection(
    db,
    "groups",
    groupId,
    "sessionInboxes",
    userId,
    "items",
  );
}

async function waitForNotification(
  db,
  groupId,
  userId,
  type,
  version = 1,
) {
  return waitFor(
    async () => {
      const snapshot = await getDocsFromServer(
        inbox(db, groupId, userId),
      );

      return snapshot.docs.find((document) => {
        const data = document.data();

        return (
          data.type === type &&
          data.sessionVersion === version
        );
      });
    },
    `${type} notification for ${userId}`,
  );
}

// ============================================
// Test 1: Session proposal notification
// ============================================

test("Proposal notifies other group members", async () => {
  const f = await fixture("proposal");

  const sessionId = await propose(f);

  const notification = await waitForNotification(
    f.student,
    f.groupId,
    f.studentId,
    "SESSION_PROPOSED",
  );

  const data = notification.data();

  assert.equal(data.recipientId, f.studentId);
  assert.equal(data.actorId, f.ownerId);
  assert.equal(data.sessionId, sessionId);
  assert.equal(data.sessionVersion, 1);
  assert.equal(data.readAt, null);

  assert.equal(
    data.title,
    "New study session",
  );

  // The proposer must not notify themselves.
  const ownerInbox = await getDocsFromServer(
    inbox(f.owner, f.groupId, f.ownerId),
  );

  assert.equal(ownerInbox.size, 0);
});

// ============================================
// Test 2: Session acceptance notification
// ============================================

test("Acceptance notifies other current members", async () => {
  const f = await fixture("acceptance");

  const sessionId = await propose(f);

  await waitForNotification(
    f.student,
    f.groupId,
    f.studentId,
    "SESSION_PROPOSED",
  );

  await accept(f, sessionId);

  const notification = await waitForNotification(
    f.owner,
    f.groupId,
    f.ownerId,
    "SESSION_ACCEPTED",
  );

  const data = notification.data();

  assert.equal(data.actorId, f.studentId);
  assert.equal(data.recipientId, f.ownerId);
  assert.equal(data.sessionId, sessionId);

  const studentInbox = await getDocsFromServer(
    inbox(f.student, f.groupId, f.studentId),
  );

  assert.equal(
    studentInbox.docs.filter(
      (document) =>
        document.data().type === "SESSION_ACCEPTED",
    ).length,
    0,
  );
});

// ============================================
// Test 3: Session revision notification
// ============================================

test("Revision creates a notification for the new version", async () => {
  const f = await fixture("revision");

  const sessionId = await propose(f);

  const original = await waitForNotification(
    f.student,
    f.groupId,
    f.studentId,
    "SESSION_PROPOSED",
  );

  await accept(f, sessionId);

  await revise(f, sessionId);

  const revised = await waitForNotification(
    f.student,
    f.groupId,
    f.studentId,
    "SESSION_REVISED",
    2,
  );

  assert.notEqual(original.id, revised.id);

  assert.equal(
    revised.data().sessionVersion,
    2,
  );

  assert.equal(
    revised.data().sessionTitle,
    "Updated Computer Vision Review",
  );

  assert.match(
    revised.data().body,
    /accept again/i,
  );
});

// ============================================
// Test 4: Notification security
// ============================================

test("Notification inbox permissions are enforced", async () => {
  const f = await fixture("permissions");

  await propose(f);

  const notification = await waitForNotification(
    f.student,
    f.groupId,
    f.studentId,
    "SESSION_PROPOSED",
  );

  const ownerView = doc(
    f.owner,
    notification.ref.path,
  );

  const outsiderView = doc(
    f.outsider,
    notification.ref.path,
  );

  // Another member cannot read this inbox.
  await assertFails(
    getDocFromServer(ownerView),
  );

  await assertFails(
    getDocsFromServer(
      inbox(f.owner, f.groupId, f.studentId),
    ),
  );

  // An outsider cannot read the notification.
  await assertFails(
    getDocFromServer(outsiderView),
  );

  // A recipient cannot create a fake notification.
  await assertFails(
    setDoc(
      doc(
        inbox(f.student, f.groupId, f.studentId),
        "fake_notification",
      ),
      {
        title: "Forged notification",
        recipientId: f.studentId,
      },
    ),
  );

  // Notification content cannot be changed.
  await assertFails(
    updateDoc(notification.ref, {
      title: "Modified notification",
    }),
  );

  // Forged read timestamps are rejected.
  await assertFails(
    updateDoc(notification.ref, {
      readAt: Timestamp.fromMillis(0),
    }),
  );

  // Marking the notification as read is permitted.
  await assertSucceeds(
    updateDoc(notification.ref, {
      readAt: serverTimestamp(),
    }),
  );

  const read = await getDocFromServer(
    notification.ref,
  );

  assert.ok(read.data().readAt instanceof Timestamp);

  // A read notification cannot be reset to unread.
  await assertFails(
    updateDoc(notification.ref, {
      readAt: null,
    }),
  );

  // Notifications cannot be deleted by clients.
  await assertFails(
    deleteDoc(notification.ref),
  );

  // Internal processing markers are private.
  await assertFails(
    getDocFromServer(
      doc(
        f.student,
        "groups",
        f.groupId,
        "sessionNotificationEvents",
        notification.id,
      ),
    ),
  );

  // Simulate membership removal using Admin SDK.
  const batch = adminDb.batch();

  batch.delete(
    f.groupRef
      .collection("members")
      .doc(f.studentId),
  );

  batch.update(f.groupRef, {
    memberCount: 1,
    membershipVersion: 2,
  });

  await batch.commit();

  // Former members cannot read their old inbox.
  await assertFails(
    getDocFromServer(notification.ref),
  );
});

// ============================================
// Test 5: Duplicate event replay
// ============================================

test("Repeated event processing does not duplicate or reset notifications", async () => {
  const f = await fixture("duplicate");

  const sessionId = await propose(f);

  const notification = await waitForNotification(
    f.student,
    f.groupId,
    f.studentId,
    "SESSION_PROPOSED",
  );

  // Mark the original notification as read.
  await updateDoc(notification.ref, {
    readAt: serverTimestamp(),
  });

  const original = (
    await getDocFromServer(notification.ref)
  ).data();

  const session = (
    await f.groupRef
      .collection("sessions")
      .doc(sessionId)
      .get()
  ).data();

  // Replay the logical proposal event concurrently.
  // Test the same event ID and a different delivery ID.
  const results = await Promise.all([
    processSessionChange(adminDb, {
      groupId: f.groupId,
      sessionId,

      eventId: original.eventId,

      before: null,
      after: session,
    }),

    processSessionChange(adminDb, {
      groupId: f.groupId,
      sessionId,

      eventId: "replayed-delivery-id",

      before: null,
      after: session,
    }),
  ]);

  assert.ok(
    results.every(
      (result) => result.status === "duplicate",
    ),
  );

  const notifications = await getDocsFromServer(
    inbox(f.student, f.groupId, f.studentId),
  );

  assert.equal(notifications.size, 1);

  const current = notifications.docs[0].data();

  // The replay must not reset the read status.
  assert.ok(
    current.readAt.isEqual(original.readAt),
  );

  assert.ok(
    current.createdAt.isEqual(original.createdAt),
  );
});

// ============================================
// Test 6: Events without eligible recipients
// ============================================

test("Events with zero recipients are still deduplicated", async () => {
  // Initially, this group has only its owner.
  const f = await fixture("empty", false);

  const sessionId = await propose(f);

  const notificationId = notificationIdFor({
    groupId: f.groupId,
    sessionId,

    type: "SESSION_PROPOSED",

    version: 1,

    actorId: f.ownerId,
  });

  const markerRef = f.groupRef
    .collection("sessionNotificationEvents")
    .doc(notificationId);

  const marker = await waitFor(
    async () => {
      const snapshot = await markerRef.get();

      return snapshot.exists
        ? snapshot.data()
        : null;
    },
    "zero-recipient event marker",
  );

  assert.equal(marker.recipientCount, 0);

  // Add a student after the event was processed.
  const batch = adminDb.batch();

  batch.set(
    f.groupRef
      .collection("members")
      .doc(f.studentId),
    {
      role: "member",
      joinedAt: new Date(),
    },
  );

  batch.update(f.groupRef, {
    memberCount: 2,
    membershipVersion: 2,
  });

  await batch.commit();

  const session = (
    await f.groupRef
      .collection("sessions")
      .doc(sessionId)
      .get()
  ).data();

  // Replaying an already processed event must
  // not send notifications to newly joined members.
  const replay = await processSessionChange(
    adminDb,
    {
      groupId: f.groupId,
      sessionId,

      eventId: marker.eventId,

      before: null,
      after: session,
    },
  );

  assert.equal(replay.status, "duplicate");

  const notifications = await getDocsFromServer(
    inbox(f.student, f.groupId, f.studentId),
  );

  assert.equal(notifications.size, 0);
});
