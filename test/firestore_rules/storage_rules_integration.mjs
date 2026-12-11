
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import {
  before,
  beforeEach,
  after,
  test,
} from "node:test";

import { readFileSync } from "node:fs";

import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from "@firebase/rules-unit-testing";

import {
  doc,
  setDoc,
  deleteDoc,
  updateDoc,
  serverTimestamp,
  getDocFromServer,
} from "firebase/firestore";

import {
  ref,
  uploadBytes,
  getMetadata,
  getBytes,
  deleteObject,
  listAll,
} from "firebase/storage";

// ============================================
// Test configuration
// ============================================

const projectId = "demo-focusnflow";

const bucketUrl =
  "gs://demo-focusnflow.appspot.com";

let groupId;

const ownerId = "owner_001";

const studentId = "student_001";

const outsiderId = "outsider_001";

const messageId = "message_001";

let imagePath;

const maxImageSize = 5 * 1024 * 1024;

// A small PNG fixture.
const validImage = Buffer.from(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJ" +
  "AAAADUlEQVQIHWP4z8DwHwAFgAI/ScLbtAAAAABJRU5ErkJggg==",
  "base64",
);

let env;

let owner;
let student;
let outsider;
let unauthenticated;

// ============================================
// Start test environment
// ============================================

before(async () => {
  if (
    !process.env.FIRESTORE_EMULATOR_HOST ||
    !process.env.FIREBASE_STORAGE_EMULATOR_HOST
  ) {
    throw new Error(
      "Run tests using firebase emulators:exec",
    );
  }

  env = await initializeTestEnvironment({
    projectId,

    firestore: {
      host: "127.0.0.1",
      port: 8080,

      rules: readFileSync(
        new URL(
          "../../firestore.rules",
          import.meta.url,
        ),
        "utf8",
      ),
    },

    storage: {
      host: "127.0.0.1",
      port: 9199,

      rules: readFileSync(
        new URL(
          "../../storage.rules",
          import.meta.url,
        ),
        "utf8",
      ),
    },
  });

  owner = env.authenticatedContext(ownerId);

  student = env.authenticatedContext(studentId);

  outsider = env.authenticatedContext(outsiderId);

  unauthenticated = env.unauthenticatedContext();
});

// ============================================
// Prepare isolated fixtures before every test
// ============================================


beforeEach(async () => {
  // Clear existing Firestore test data.
  await env.clearFirestore();

  // Attempt to clear Storage test data.
  await env.clearStorage();

  // Generate a unique group for every test.
  // This prevents leftover Storage objects
  // from interfering with subsequent tests.
  groupId = `group_storage_${randomUUID()}`;

  imagePath =
    `groups/${groupId}/chatImages/` +
    `${ownerId}/${messageId}`;

  await env.withSecurityRulesDisabled(
    async (context) => {
      const db = context.firestore();

      await setDoc(
        doc(db, "groups", groupId),
        {
          name: "Storage Test Group",
          courseId: "csc_8830",
          capacity: 5,
          memberCount: 2,
          membershipVersion: 1,
          createdAt: new Date(),
        },
      );

      await setDoc(
        doc(
          db,
          "groups",
          groupId,
          "members",
          ownerId,
        ),
        {
          role: "owner",
          joinedAt: new Date(),
        },
      );

      await setDoc(
        doc(
          db,
          "groups",
          groupId,
          "members",
          studentId,
        ),
        {
          role: "member",
          joinedAt: new Date(),
        },
      );
    },
  );
});


after(async () => {
  await env?.cleanup();
});

// ============================================
// Helper methods
// ============================================

function imageRef(context, path = imagePath) {
  return ref(
    context.storage(bucketUrl),
    path,
  );
}

function uploadImage(
  context,
  path = imagePath,
  bytes = validImage,
  contentType = "image/png",
) {
  return uploadBytes(
    imageRef(context, path),
    bytes,
    {
      contentType,
    },
  );
}

function imageMessageData() {
  return {
    senderId: ownerId,

    text: "Computer Vision notes",

    type: "image",

    imagePath,

    imageContentType: "image/png",

    imageSize: validImage.length,

    isDeleted: false,

    deletedAt: null,

    createdAt: serverTimestamp(),

    clientCreatedAt: new Date(),
  };
}

async function seedLinkedMessage() {
  // Upload using authenticated client permissions.
  await assertSucceeds(
    uploadImage(owner),
  );

  // Create the linked message using real
  // Firestore client security rules.
  const db = owner.firestore();

  const messageRef = doc(
    db,
    "groups",
    groupId,
    "messages",
    messageId,
  );

  await assertSucceeds(
    setDoc(
      messageRef,
      imageMessageData(),
    ),
  );

  const stored = await getDocFromServer(
    messageRef,
  );

  assert.equal(
    stored.data().type,
    "image",
  );

  assert.equal(
    stored.data().imagePath,
    imagePath,
  );
}


// ============================================
// Test 1 — Valid PNG upload
// ============================================

test("Group member can upload a PNG image", async () => {
  const result = await assertSucceeds(
    uploadImage(owner),
  );

  assert.equal(
    result.metadata.contentType,
    "image/png",
  );

  assert.equal(
    result.metadata.size,
    validImage.length,
  );
});

// ============================================
// Test 2 — JPEG MIME type
// ============================================

test("JPEG content type is permitted", async () => {
  // The Storage rules validate declared MIME
  // metadata, not the underlying image encoding.
  const result = await assertSucceeds(
    uploadImage(
      owner,
      imagePath,
      validImage,
      "image/jpeg",
    ),
  );

  assert.equal(
    result.metadata.contentType,
    "image/jpeg",
  );
});

// ============================================
// Test 3 — Invalid file type
// ============================================

test("Non-image files are rejected", async () => {
  await assertFails(
    uploadImage(
      owner,
      imagePath,
      validImage,
      "application/pdf",
    ),
  );
});

// ============================================
// Test 4 — Maximum size boundary
// ============================================

test("Files exactly at the size limit are permitted", async () => {
  const boundaryBytes =
    new Uint8Array(maxImageSize);

  const result = await assertSucceeds(
    uploadImage(
      owner,
      imagePath,
      boundaryBytes,
      "image/png",
    ),
  );

  assert.equal(
    result.metadata.size,
    maxImageSize,
  );
});

// ============================================
// Test 5 — Oversized file
// ============================================

test("Files exceeding 5 MiB are rejected", async () => {
  const oversized =
    new Uint8Array(maxImageSize + 1);

  await assertFails(
    uploadImage(
      owner,
      imagePath,
      oversized,
      "image/png",
    ),
  );
});

// ============================================
// Test 6 — Ownership enforcement
// ============================================

test("Member cannot upload under another user's ID", async () => {
  await assertFails(
    uploadImage(student, imagePath),
  );
});

// ============================================
// Test 7 — Outsider upload
// ============================================

test("Nonmember cannot upload an image", async () => {
  const outsiderPath =
    `groups/${groupId}/chatImages/` +
    `${outsiderId}/outsider_message`;

  await assertFails(
    uploadImage(outsider, outsiderPath),
  );
});

// ============================================
// Test 8 — Authentication required
// ============================================

test("Unauthenticated image uploads are rejected", async () => {
  await assertFails(
    uploadImage(unauthenticated),
  );
});

// ============================================
// Test 9 — Linked image read
// ============================================

test("Current group member can download a linked image", async () => {
  await seedLinkedMessage();

  const metadata = await assertSucceeds(
    getMetadata(
      imageRef(student),
    ),
  );

  assert.equal(
    metadata.contentType,
    "image/png",
  );

  const bytes = await assertSucceeds(
    getBytes(
      imageRef(student),
      maxImageSize,
    ),
  );

  assert.deepEqual(
    Buffer.from(bytes),
    validImage,
  );
});

// ============================================
// Test 10 — Unlinked images
// ============================================

test("Unlinked image cannot be downloaded", async () => {
  await assertSucceeds(
    uploadImage(owner),
  );

  // No corresponding chat message exists.
  await assertFails(
    getMetadata(
      imageRef(student),
    ),
  );
});

// ============================================
// Test 11 — Outsider reads
// ============================================

test("Nonmember cannot read a linked image", async () => {
  await seedLinkedMessage();

  await assertFails(
    getMetadata(
      imageRef(outsider),
    ),
  );

  await assertFails(
    getBytes(
      imageRef(outsider),
      maxImageSize,
    ),
  );
});

// ============================================
// Test 12 — Membership removal
// ============================================

test("Removed member loses attachment access", async () => {
  await seedLinkedMessage();

  // Initially permitted.
  await assertSucceeds(
    getMetadata(
      imageRef(student),
    ),
  );

  // Remove the student's membership.
  await env.withSecurityRulesDisabled(
    async (context) => {
      const db = context.firestore();

      await deleteDoc(
        doc(
          db,
          "groups",
          groupId,
          "members",
          studentId,
        ),
      );

      await updateDoc(
        doc(db, "groups", groupId),
        {
          memberCount: 1,
          membershipVersion: 2,
        },
      );
    },
  );

  await assertFails(
    getMetadata(
      imageRef(student),
    ),
  );

  await assertFails(
    getBytes(
      imageRef(student),
      maxImageSize,
    ),
  );
});

// ============================================
// Test 13 — Deleted message
// ============================================


test("Deleted chat attachment becomes inaccessible", async () => {
  await seedLinkedMessage();

  const ownerMessage = doc(
    owner.firestore(),
    "groups",
    groupId,
    "messages",
    messageId,
  );

  const studentMessage = doc(
    student.firestore(),
    "groups",
    groupId,
    "messages",
    messageId,
  );

  // Another member cannot delete the image message.
  await assertFails(
    updateDoc(studentMessage, {
      text: "",
      isDeleted: true,
      deletedAt: serverTimestamp(),
    }),
  );

  // The original sender can soft-delete it.
  await assertSucceeds(
    updateDoc(ownerMessage, {
      text: "",
      isDeleted: true,
      deletedAt: serverTimestamp(),
    }),
  );

  const deleted = await getDocFromServer(
    studentMessage,
  );

  assert.equal(
    deleted.data().isDeleted,
    true,
  );

  // Neither member can retrieve the deleted image.
  await assertFails(
    getMetadata(imageRef(student)),
  );

  await assertFails(
    getBytes(imageRef(student), maxImageSize),
  );

  await assertFails(
    getMetadata(imageRef(owner)),
  );
});

// ============================================
// Test 14 — Immutable files
// ============================================

test("Existing attachments cannot be overwritten", async () => {
  await seedLinkedMessage();

  await assertFails(
    uploadImage(owner),
  );

  await assertFails(
    uploadImage(student),
  );
});

// ============================================
// Test 15 — Direct deletion
// ============================================

test("Clients cannot directly delete attachment files", async () => {
  await seedLinkedMessage();

  await assertFails(
    deleteObject(
      imageRef(owner),
    ),
  );

  await assertFails(
    deleteObject(
      imageRef(student),
    ),
  );
});

// ============================================
// Test 16 — Storage listing
// ============================================

test("Clients cannot list stored group images", async () => {
  await seedLinkedMessage();

  const folder = ref(
    owner.storage(bucketUrl),
    `groups/${groupId}/chatImages/${ownerId}`,
  );

  await assertFails(
    listAll(folder),
  );
});


// ============================================
// Test 17 — Forged attachment paths
// ============================================

test("Image messages cannot reference another user's attachment", async () => {
  const db = student.firestore();

  const messageRef = doc(
    db,
    "groups",
    groupId,
    "messages",
    messageId,
  );

  await assertFails(
    setDoc(messageRef, {
      ...imageMessageData(),

      senderId: studentId,

      // Deliberately reference the owner's path.
      imagePath,
    }),
  );
});

// ============================================
// Test 18 — Outsider message creation
// ============================================

test("Outsiders cannot publish image messages", async () => {
  const db = outsider.firestore();

  const messageRef = doc(
    db,
    "groups",
    groupId,
    "messages",
    messageId,
  );

  await assertFails(
    setDoc(messageRef, {
      ...imageMessageData(),

      senderId: outsiderId,

      imagePath:
        `groups/${groupId}/chatImages/` +
        `${outsiderId}/${messageId}`,
    }),
  );
});

// ============================================
// Test 19 — Stored object metadata mismatch
// ============================================

test("Incorrect image metadata prevents downloads", async () => {
  await assertSucceeds(
    uploadImage(owner),
  );

  const messageRef = doc(
    owner.firestore(),
    "groups",
    groupId,
    "messages",
    messageId,
  );

  // Firestore cannot directly inspect Storage
  // objects, so the Storage read rule performs
  // the actual metadata comparison.
  await assertSucceeds(
    setDoc(messageRef, {
      ...imageMessageData(),

      imageSize: validImage.length + 1,
    }),
  );

  await assertFails(
    getMetadata(imageRef(student)),
  );

  await assertFails(
    getBytes(
      imageRef(student),
      maxImageSize,
    ),
  );
});

// ============================================
// Test 20 — Immutable attachment metadata
// ============================================

test("Image attachment metadata cannot be modified", async () => {
  await seedLinkedMessage();

  const messageRef = doc(
    owner.firestore(),
    "groups",
    groupId,
    "messages",
    messageId,
  );

  await assertFails(
    updateDoc(messageRef, {
      imagePath:
        `groups/${groupId}/chatImages/` +
        `${ownerId}/different_message`,
    }),
  );

  await assertFails(
    updateDoc(messageRef, {
      imageSize: 100,
    }),
  );

  await assertFails(
    updateDoc(messageRef, {
      imageContentType: "image/jpeg",
    }),
  );

  await assertFails(
    updateDoc(messageRef, {
      text: "Edited image caption",
    }),
  );
});

// ============================================
// Test 21 — Unlinked attachment immutability
// ============================================

test("Unlinked uploaded images cannot be overwritten", async () => {
  await assertSucceeds(
    uploadImage(owner),
  );

  const replacement = Buffer.concat([
    validImage,
    Buffer.from([0x01]),
  ]);

  await assertFails(
    uploadImage(
      owner,
      imagePath,
      replacement,
      "image/png",
    ),
  );
});

