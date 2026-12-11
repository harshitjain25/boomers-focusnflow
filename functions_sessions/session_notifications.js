
const { createHash } = require("node:crypto");

const {
  FieldValue,
  Timestamp,
} = require("firebase-admin/firestore");

// Must match the maximum group capacity.
const MAX_GROUP_MEMBERS = 20;

// ============================================
// Detect meaningful session changes
// ============================================

function detectSessionChange(before, after) {
  // Ignore deleted or invalid sessions.
  if (
    !after ||
    typeof after.proposerId !== "string" ||
    typeof after.title !== "string" ||
    !Number.isInteger(after.version) ||
    after.version < 1 ||
    !Array.isArray(after.acceptedIds)
  ) {
    return null;
  }

  // New session proposal.
  if (!before && after.version === 1) {
    return {
      type: "SESSION_PROPOSED",
      actorId: after.proposerId,
    };
  }

  if (!before) return null;

  // Revision creates a new session version.
  if (after.version === before.version + 1) {
    return {
      type: "SESSION_REVISED",
      actorId: after.proposerId,
    };
  }

  // Acceptance must belong to the same version.
  if (
    after.version !== before.version ||
    !Array.isArray(before.acceptedIds)
  ) {
    return null;
  }

  // Identify the newly accepted attendee.
  const newlyAccepted = after.acceptedIds.filter(
    (uid) => !before.acceptedIds.includes(uid),
  );

  // The scheduling processor adds one attendee
  // per successful acceptance transaction.
  if (newlyAccepted.length === 1) {
    return {
      type: "SESSION_ACCEPTED",
      actorId: newlyAccepted[0],
    };
  }

  // Ignore unrelated updates.
  return null;
}

// ============================================
// Generate deterministic event identifiers
// ============================================

function notificationIdFor({
  groupId,
  sessionId,
  type,
  version,
  actorId,
}) {
  const logicalEvent = JSON.stringify([
    groupId,
    sessionId,
    type,
    version,
    actorId,
  ]);

  return createHash("sha256")
    .update(logicalEvent)
    .digest("hex");
}

// ============================================
// Notification content
// ============================================

function notificationContent(type, sessionTitle) {
  switch (type) {
    case "SESSION_PROPOSED":
      return {
        title: "New study session",
        body: `A new session "${sessionTitle}" was proposed.`,
      };

    case "SESSION_ACCEPTED":
      return {
        title: "Session accepted",
        body: `A member accepted "${sessionTitle}".`,
      };

    case "SESSION_REVISED":
      return {
        title: "Study session revised",
        body:
          `"${sessionTitle}" has changed. ` +
          "Review the updated schedule and accept again.",
      };

    default:
      throw new Error("Unknown notification type");
  }
}

// ============================================
// Transactional notification processor
// ============================================

async function processSessionChange(
  db,
  {
    groupId,
    sessionId,
    eventId,
    before,
    after,
  },
) {
  // Never access production Firestore.
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error("Firestore emulator is required");
  }

  const change = detectSessionChange(before, after);

  if (!change) {
    return {
      status: "ignored",
      notificationCount: 0,
    };
  }

  const { type, actorId } = change;

  if (
    typeof actorId !== "string" ||
    actorId.length === 0 ||
    actorId.includes("/")
  ) {
    throw new Error("Invalid notification actor");
  }

  const notificationId = notificationIdFor({
    groupId,
    sessionId,
    type,
    version: after.version,
    actorId,
  });

  const groupRef = db
    .collection("groups")
    .doc(groupId);

  const eventRef = groupRef
    .collection("sessionNotificationEvents")
    .doc(notificationId);

  const content = notificationContent(
    type,
    after.title,
  );

  return db.runTransaction(async (tx) => {
    // Check for an already processed logical event.
    const existingEvent = await tx.get(eventRef);

    if (existingEvent.exists) {
      return {
        status: "duplicate",
        notificationId,
        notificationCount: 0,
      };
    }

    const group = await tx.get(groupRef);

    if (!group.exists) {
      return {
        status: "ignored",
        notificationCount: 0,
      };
    }

    // Read current group membership.
    const members = await tx.get(
      groupRef
        .collection("members")
        .limit(MAX_GROUP_MEMBERS + 1),
    );

    if (members.size > MAX_GROUP_MEMBERS) {
      throw new Error("Group member limit exceeded");
    }

    // Only current members receive notifications.
    // Do not notify the user who performed the action.
    const recipients = members.docs.filter((member) => {
      const role = member.data().role;

      return (
        member.id !== actorId &&
        ["owner", "member"].includes(role)
      );
    });

    // All transaction reads are complete.
    // Create one notification per recipient.
    for (const recipient of recipients) {
      const inboxRef = groupRef
        .collection("sessionInboxes")
        .doc(recipient.id)
        .collection("items")
        .doc(notificationId);

      tx.set(inboxRef, {
        notificationId,
        eventId,

        recipientId: recipient.id,
        actorId,

        groupId,
        sessionId,

        type,

        title: content.title,
        body: content.body,

        sessionTitle: after.title,
        sessionVersion: after.version,

        // The original session modification time.
        occurredAt:
          after.updatedAt instanceof Timestamp
            ? after.updatedAt
            : FieldValue.serverTimestamp(),

        // Notification processing time.
        createdAt: FieldValue.serverTimestamp(),

        // Null means unread.
        readAt: null,
      });
    }

    // Store the processing marker atomically with
    // all notification documents.
    tx.set(eventRef, {
      notificationId,
      eventId,

      groupId,
      sessionId,

      type,
      actorId,

      sessionVersion: after.version,

      recipientIds: recipients.map(
        (recipient) => recipient.id,
      ),

      recipientCount: recipients.length,

      processedAt: FieldValue.serverTimestamp(),
    });

    return {
      status: "processed",
      notificationId,
      notificationCount: recipients.length,
    };
  });
}

// Export helpers for the trigger and integration tests.
module.exports = {
  detectSessionChange,
  notificationIdFor,
  processSessionChange,
};
