
import assert from "node:assert/strict";

import {
  before,
  after,
  test,
} from "node:test";

import {
  initializeTestEnvironment,
  assertFails,
} from "@firebase/rules-unit-testing";

import {
  collection,
  doc,
  setDoc,
  updateDoc,
  getDocFromServer,
  serverTimestamp,
  Timestamp,
} from "firebase/firestore";

const projectId = "demo-focusnflow";

let env;

// =============================================
// Test setup
// =============================================

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: "127.0.0.1",
      port: 8080,
    },
  });

  await env.clearFirestore();
});

after(async () => {
  await env?.cleanup();
});

// Create isolated groups and users for each test.
async function fixture(suffix) {
  const ownerId = `owner_${suffix}`;
  const studentId = `student_${suffix}`;

  const groupA = `group_a_${suffix}`;
  const groupB = `group_b_${suffix}`;

  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();

    for (const groupId of [groupA, groupB]) {

      await setDoc(doc(db, "groups", groupId), {
        courseId: "demo_course",
        name: "Demo Study Group",
        capacity: 5,
        memberCount: 2,
        membershipVersion: 1,
        createdAt: Timestamp.now(),
      });

      await setDoc(
        doc(db, "groups", groupId, "members", ownerId),
        {
          role: "owner",
          joinedAt: Timestamp.now(),
        },
      );

      await setDoc(
        doc(db, "groups", groupId, "members", studentId),
        {
          role: "member",
          joinedAt: Timestamp.now(),
        },
      );
    }
  });

  return {
    ownerId,
    studentId,
    groupA,
    groupB,
    owner: env.authenticatedContext(ownerId).firestore(),
    student: env.authenticatedContext(studentId).firestore(),
    outsider: env.authenticatedContext(
      `outsider_${suffix}`,
    ).firestore(),
  };
}

// Generate future timestamps.
function futureTime(minutes = 0) {
  return Timestamp.fromMillis(
    Date.now() +
    48 * 60 * 60 * 1000 +
    minutes * 60 * 1000,
  );
}

// Add minutes to a timestamp.
function offset(time, minutes) {
  return Timestamp.fromMillis(
    time.toMillis() + minutes * 60 * 1000,
  );
}

// Submit a session request.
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
    collection(db, "groups", groupId, "sessionRequests"),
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

  return ref;
}

// Wait until the Cloud Function processes the request.
async function waitForResult(ref) {
  const deadline = Date.now() + 30000;

  while (Date.now() < deadline) {
    const snapshot = await getDocFromServer(ref);
    const data = snapshot.data();

    if (data && data.status !== "pending") {
      return data;
    }

    await new Promise((resolve) =>
      setTimeout(resolve, 200),
    );
  }

  throw new Error(
    `Cloud Function did not process request: ${ref.id}`,
  );
}

// Create a study session.
async function propose(
  f,
  groupId,
  startAt,
  endAt,
) {
  const ref = await submit(
    f.owner,
    groupId,
    f.ownerId,
    "propose",
    {
      expectedVersion: 0,
      title: "Study Session",
      startAt,
      endAt,
    },
  );

  const result = await waitForResult(ref);

  assert.equal(
    result.resultCode,
    "SESSION_CREATED",
  );

  return ref.id;
}

// Accept an existing session.
async function accept(
  f,
  groupId,
  sessionId,
  version = 1,
) {
  const ref = await submit(
    f.student,
    groupId,
    f.studentId,
    "accept",
    {
      sessionId,
      expectedVersion: version,
    },
  );

  return waitForResult(ref);
}

function sessionRef(db, groupId, sessionId) {
  return doc(
    db,
    "groups",
    groupId,
    "sessions",
    sessionId,
  );
}

// =============================================
// Test 1: Create a session
// =============================================

test("Proposal creates a session without reservations", async () => {
  const f = await fixture("proposal");
  const start = futureTime();

  const id = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  const session = (
    await getDocFromServer(
      sessionRef(f.owner, f.groupA, id),
    )
  ).data();

  assert.equal(session.version, 1);
  assert.equal(session.status, "proposed");
  assert.deepEqual(session.acceptedIds, []);
});

// =============================================
// Test 2: Cross-group conflict detection
// =============================================

test("Overlapping cross-group acceptance is rejected", async () => {
  const f = await fixture("conflict");
  const start = futureTime();

  const a = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  const b = await propose(
    f,
    f.groupB,
    offset(start, 30),
    offset(start, 90),
  );

  const first = await accept(f, f.groupA, a);
  const second = await accept(f, f.groupB, b);

  assert.equal(
    first.resultCode,
    "SESSION_ACCEPTED",
  );

  assert.equal(
    second.resultCode,
    "TIME_CONFLICT",
  );
});

// =============================================
// Test 3: Concurrent acceptance requests
// =============================================

test("Concurrent overlapping requests allow only one acceptance", async () => {
  const f = await fixture("concurrent");
  const start = futureTime();

  const a = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  const b = await propose(
    f,
    f.groupB,
    offset(start, 30),
    offset(start, 90),
  );

  // Both requests are submitted concurrently.
  const results = await Promise.all([
    accept(f, f.groupA, a),
    accept(f, f.groupB, b),
  ]);

  assert.equal(
    results.filter(
      (r) => r.resultCode === "SESSION_ACCEPTED",
    ).length,
    1,
  );

  assert.equal(
    results.filter(
      (r) => r.resultCode === "TIME_CONFLICT",
    ).length,
    1,
  );

  // Verify the actual committed session state.
  const sessions = await Promise.all([
    getDocFromServer(
      sessionRef(f.owner, f.groupA, a),
    ),
    getDocFromServer(
      sessionRef(f.owner, f.groupB, b),
    ),
  ]);

  const acceptedCount = sessions.reduce(
    (count, snapshot) =>
      count + snapshot.data().acceptedIds.length,
    0,
  );

  assert.equal(acceptedCount, 1);

  // Verify that only one calendar reservation exists.
  await env.withSecurityRulesDisabled(async (context) => {
    const calendar = await getDocFromServer(
      doc(
        context.firestore(),
        "sessionCalendars",
        f.studentId,
      ),
    );

    assert.equal(
      calendar.data().entries.length,
      1,
    );
  });
});

// =============================================
// Test 4: Back-to-back sessions
// =============================================

test("Back-to-back sessions can both be accepted", async () => {
  const f = await fixture("adjacent");
  const start = futureTime();

  const a = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  const b = await propose(
    f,
    f.groupB,
    offset(start, 60),
    offset(start, 120),
  );

  const first = await accept(f, f.groupA, a);
  const second = await accept(f, f.groupB, b);

  assert.equal(
    first.resultCode,
    "SESSION_ACCEPTED",
  );

  assert.equal(
    second.resultCode,
    "SESSION_ACCEPTED",
  );
});

// =============================================
// Test 5: Duplicate acceptance
// =============================================

test("Repeated acceptance does not duplicate reservations", async () => {
  const f = await fixture("duplicate");
  const start = futureTime();

  const id = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  await accept(f, f.groupA, id);

  const duplicate = await accept(
    f,
    f.groupA,
    id,
  );

  assert.equal(
    duplicate.resultCode,
    "ALREADY_ACCEPTED",
  );

  const session = (
    await getDocFromServer(
      sessionRef(f.owner, f.groupA, id),
    )
  ).data();

  assert.deepEqual(
    session.acceptedIds,
    [f.studentId],
  );

  await env.withSecurityRulesDisabled(async (context) => {
    const calendar = await getDocFromServer(
      doc(
        context.firestore(),
        "sessionCalendars",
        f.studentId,
      ),
    );

    assert.equal(
      calendar.data().entries.length,
      1,
    );
  });
});

// =============================================
// Test 6: Revision and stale version handling
// =============================================

test("Revision releases reservations and rejects stale requests", async () => {
  const f = await fixture("revision");
  const start = futureTime();

  const a = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  await accept(f, f.groupA, a);

  const request = await submit(
    f.owner,
    f.groupA,
    f.ownerId,
    "revise",
    {
      sessionId: a,
      expectedVersion: 1,
      title: "Revised Study Session",
      startAt: offset(start, 120),
      endAt: offset(start, 180),
    },
  );

  const revised = await waitForResult(request);

  assert.equal(
    revised.resultCode,
    "SESSION_REVISED",
  );

  const updated = (
    await getDocFromServer(
      sessionRef(f.owner, f.groupA, a),
    )
  ).data();

  assert.equal(updated.version, 2);
  assert.deepEqual(updated.acceptedIds, []);

  // The old version should no longer be accepted.
  const stale = await accept(
    f,
    f.groupA,
    a,
    1,
  );

  assert.equal(
    stale.resultCode,
    "STALE_VERSION",
  );

  // The old time reservation should now be released.
  const b = await propose(
    f,
    f.groupB,
    start,
    offset(start, 60),
  );

  const available = await accept(
    f,
    f.groupB,
    b,
  );

  assert.equal(
    available.resultCode,
    "SESSION_ACCEPTED",
  );
});

// =============================================
// Test 7: Unauthorized access
// =============================================

test("Nonmembers and direct session modifications are rejected", async () => {
  const f = await fixture("permissions");
  const start = futureTime();

  const id = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  await assertFails(
    getDocFromServer(
      sessionRef(f.outsider, f.groupA, id),
    ),
  );

  await assertFails(
    submit(
      f.outsider,
      f.groupA,
      "outsider_permissions",
      "accept",
      {
        sessionId: id,
      },
    ),
  );

  // Prevent direct session modifications.
  await assertFails(
    updateDoc(
      sessionRef(f.student, f.groupA, id),
      {
        acceptedIds: [f.studentId],
        status: "confirmed",
      },
    ),
  );

  // Prevent calendar manipulation.
  await assertFails(
    setDoc(
      doc(
        f.student,
        "sessionCalendars",
        f.studentId,
      ),
      {
        entries: [],
      },
    ),
  );
});

// =============================================
// Test 8: Unauthorized revision
// =============================================

test("Ordinary member cannot revise another member's session", async () => {
  const f = await fixture("unauthorized_revision");
  const start = futureTime();

  const id = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  const request = await submit(
    f.student,
    f.groupA,
    f.studentId,
    "revise",
    {
      sessionId: id,
      title: "Unauthorized Revision",
      startAt: offset(start, 60),
      endAt: offset(start, 120),
    },
  );

  const result = await waitForResult(request);

  assert.equal(
    result.resultCode,
    "NOT_PROPOSER",
  );
});

// =============================================
// Test 9: Request immutability
// =============================================

test("Processed request cannot be edited by its creator", async () => {
  const f = await fixture("immutable_request");
  const start = futureTime();

  const id = await propose(
    f,
    f.groupA,
    start,
    offset(start, 60),
  );

  const request = await submit(
    f.student,
    f.groupA,
    f.studentId,
    "accept",
    {
      sessionId: id,
    },
  );

  await waitForResult(request);

  await assertFails(
    updateDoc(request, {
      status: "pending",
    }),
  );
});
