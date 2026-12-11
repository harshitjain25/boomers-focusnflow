
const { initializeApp } = require("firebase-admin/app");

const {
  getFirestore,
  Timestamp,
  FieldValue,
} = require("firebase-admin/firestore");

const {
  onDocumentCreated,
} = require("firebase-functions/v2/firestore");

// Use the isolated local emulator project.
initializeApp({
  projectId: "demo-focusnflow",
});

const db = getFirestore();

const MIN_DURATION_MS = 15 * 60 * 1000;
const MAX_DURATION_MS = 3 * 60 * 60 * 1000;
const HORIZON_MS = 30 * 24 * 60 * 60 * 1000;

const MAX_ATTENDEES = 20;
const MAX_RESERVATIONS = 100;

// Validate document IDs.
function validId(value) {
  return (
    typeof value === "string" &&
    /^[A-Za-z0-9_-]{1,128}$/.test(value)
  );
}

// Validate session timing.
function validRange(start, end, now) {
  if (!(start instanceof Timestamp)) return false;
  if (!(end instanceof Timestamp)) return false;

  const startMs = start.toMillis();
  const endMs = end.toMillis();

  const duration = endMs - startMs;

  return (
    startMs > now &&
    endMs <= now + HORIZON_MS &&
    duration >= MIN_DURATION_MS &&
    duration <= MAX_DURATION_MS
  );
}

// Validate session title.
function validTitle(title) {
  return (
    typeof title === "string" &&
    title.trim().length > 0 &&
    title.trim().length <= 80
  );
}

// Strict inequalities allow back-to-back sessions.
function overlaps(aStart, aEnd, bStart, bEnd) {
  return aStart < bEnd && bStart < aEnd;
}

// Read existing calendar reservations.
function readEntries(snapshot) {
  if (!snapshot.exists) return [];

  const entries = snapshot.data().entries;

  if (!Array.isArray(entries)) {
    throw new Error("Invalid calendar data");
  }

  return entries;
}

// =============================================
// Main session request processor
// =============================================

async function processRequest(groupId, requestId) {
  // Prevent accidental access to live Firestore.
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error("Firestore emulator is required");
  }

  const groupRef = db.collection("groups").doc(groupId);

  const requestRef = groupRef
    .collection("sessionRequests")
    .doc(requestId);

  await db.runTransaction(async (tx) => {
    const requestSnapshot = await tx.get(requestRef);

    if (!requestSnapshot.exists) return;

    const req = requestSnapshot.data();

    // Idempotency: do not process completed requests again.
    if (req.status !== "pending") return;

    function finish(status, resultCode) {
      tx.update(requestRef, {
        status,
        resultCode,
        processedAt: FieldValue.serverTimestamp(),
      });
    }

    // Validate incoming request.
    if (
      !validId(req.sessionId) ||
      typeof req.actorId !== "string" ||
      req.actorId.length === 0 ||
      req.actorId.includes("/") ||
      !["propose", "accept", "revise"].includes(req.action)
    ) {
      finish("rejected", "INVALID_REQUEST");
      return;
    }

    const memberRef = groupRef
      .collection("members")
      .doc(req.actorId);

    const sessionRef = groupRef
      .collection("sessions")
      .doc(req.sessionId);

    const [group, membership, sessionSnapshot] =
      await tx.getAll(
        groupRef,
        memberRef,
        sessionRef,
      );

    // Recheck membership on the server.
    if (
      !group.exists ||
      !membership.exists ||
      !["owner", "member"].includes(
        membership.data().role,
      )
    ) {
      finish("rejected", "NOT_A_MEMBER");
      return;
    }

    const now = Date.now();

    // =========================================
    // 1. PROPOSE SESSION
    // =========================================

    if (req.action === "propose") {
      if (
        req.sessionId !== requestId ||
        req.expectedVersion !== 0 ||
        sessionSnapshot.exists ||
        !validTitle(req.title) ||
        !validRange(req.startAt, req.endAt, now)
      ) {
        finish("rejected", "INVALID_PROPOSAL");
        return;
      }

      // Creating a proposal does not reserve time.
      tx.set(sessionRef, {
        groupId,
        proposerId: req.actorId,
        title: req.title.trim(),
        startAt: req.startAt,
        endAt: req.endAt,
        version: 1,
        acceptedIds: [],
        status: "proposed",
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      finish("applied", "SESSION_CREATED");
      return;
    }

    // Accept and revise require an existing session.
    if (!sessionSnapshot.exists) {
      finish("rejected", "SESSION_NOT_FOUND");
      return;
    }

    const session = sessionSnapshot.data();

    // Reject requests for outdated versions.
    if (req.expectedVersion !== session.version) {
      finish("rejected", "STALE_VERSION");
      return;
    }

    const startMs = session.startAt.toMillis();
    const endMs = session.endAt.toMillis();

    if (startMs <= now) {
      finish("rejected", "SESSION_ALREADY_STARTED");
      return;
    }

    // =========================================
    // 2. ACCEPT SESSION
    // =========================================

    if (req.action === "accept") {

      // Prevent duplicate acceptance.
      if (session.acceptedIds.includes(req.actorId)) {
        finish("applied", "ALREADY_ACCEPTED");
        return;
      }

      if (session.acceptedIds.length >= MAX_ATTENDEES) {
        finish("rejected", "SESSION_FULL");
        return;
      }

      // Calendar is shared across all course groups.
      const calendarRef = db
        .collection("sessionCalendars")
        .doc(req.actorId);

      const calendarSnapshot =
        await tx.get(calendarRef);

      // Ignore reservations that have already ended.
      const entries = readEntries(calendarSnapshot)
        .filter((entry) => entry.endMs > now);

      // Check conflicts across ALL groups.
      const conflict = entries.some((entry) =>
        overlaps(
          startMs,
          endMs,
          entry.startMs,
          entry.endMs,
        ),
      );

      if (conflict) {
        finish("rejected", "TIME_CONFLICT");
        return;
      }

      if (entries.length >= MAX_RESERVATIONS) {
        finish("rejected", "CALENDAR_LIMIT");
        return;
      }

      entries.push({
        groupId,
        sessionId: req.sessionId,
        startMs,
        endMs,
      });

      // Reserve the student's time.
      tx.set(calendarRef, {
        entries,
        updatedAt: FieldValue.serverTimestamp(),
      });

      // Update session attendance atomically.
      tx.update(sessionRef, {
        acceptedIds: [
          ...session.acceptedIds,
          req.actorId,
        ],
        status: "confirmed",
        updatedAt: FieldValue.serverTimestamp(),
      });

      finish("applied", "SESSION_ACCEPTED");
      return;
    }

    // =========================================
    // 3. REVISE SESSION
    // =========================================

    if (req.action === "revise") {

      // Only the original proposer can revise.
      if (session.proposerId !== req.actorId) {
        finish("rejected", "NOT_PROPOSER");
        return;
      }

      if (
        !validTitle(req.title) ||
        !validRange(req.startAt, req.endAt, now)
      ) {
        finish("rejected", "INVALID_REVISION");
        return;
      }

      // Find calendars of all accepted attendees.
      const calendarRefs = session.acceptedIds.map(
        (uid) =>
          db.collection("sessionCalendars").doc(uid),
      );

      // Complete all reads before performing writes.
      const calendars = calendarRefs.length > 0
        ? await tx.getAll(...calendarRefs)
        : [];

      // Release previous reservations.
      for (const calendar of calendars) {
        const entries = readEntries(calendar).filter(
          (entry) =>
            entry.groupId !== groupId ||
            entry.sessionId !== req.sessionId,
        );

        tx.set(calendar.ref, {
          entries,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      // Revision requires attendees to accept again.
      tx.update(sessionRef, {
        title: req.title.trim(),
        startAt: req.startAt,
        endAt: req.endAt,
        version: session.version + 1,
        acceptedIds: [],
        status: "proposed",
        updatedAt: FieldValue.serverTimestamp(),
      });

      finish("applied", "SESSION_REVISED");
    }
  });
}

// =============================================
// Firestore-triggered Cloud Function #1
// =============================================

exports.processSessionRequest = onDocumentCreated(
  "groups/{groupId}/sessionRequests/{requestId}",
  async (event) => {
    await processRequest(
      event.params.groupId,
      event.params.requestId,
    );
  },
);


// ============================================
// Cloud Function #2 — Session Notifications
// ============================================

const {
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");

const {
  processSessionChange,
} = require("./session_notifications");

exports.notifySessionChange = onDocumentWritten(
  "groups/{groupId}/sessions/{sessionId}",

  async (event) => {
    if (!event.data) return;

    const before = event.data.before.exists
      ? event.data.before.data()
      : null;

    const after = event.data.after.exists
      ? event.data.after.data()
      : null;

    const result = await processSessionChange(db, {
      groupId: event.params.groupId,
      sessionId: event.params.sessionId,

      eventId: event.id,

      before,
      after,
    });

    console.log("Session notification result:", {
      groupId: event.params.groupId,
      sessionId: event.params.sessionId,

      status: result.status,
      notificationCount: result.notificationCount,
    });
  },
);

