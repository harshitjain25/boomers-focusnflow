
import assert from "node:assert/strict";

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

const groupId = "group_storage_001";

const ownerId = "owner_001";

const studentId = "student_001";

const outsiderId = "outsider_001";

const messageId = "message_001";

const imagePath =
  `groups/${groupId}/chatImages/` +
  `${ownerId}/${messageId}`;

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
  await env.clearFirestore();

  await env.clearStorage();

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

async function seedLinkedMessage() {
  // First upload using normal client rules.
  await assertSucceeds(
    uploadImage(owner),
  );

  // Create a trusted test fixture for the
  // linked image message.
  //
  // Attachment-message Firestore rules will
  // be implemented in the next milestone.
  await env.withSecurityRulesDisabled(
    async (context) => {
      await setDoc(
        doc(
          context.firestore(),
          "groups",
          groupId,
          "messages",
          messageId,
        ),
        {
          senderId: ownerId,

          text: "Computer Vision notes",

          type: "image",

          imagePath,

          imageContentType: "image/png",

          imageSize: validImage.length,

          isDeleted: false,

          deletedAt: null,

          createdAt: new Date(),

          clientCreatedAt: new Date(),
        },
      );
    },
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

  await env.withSecurityRulesDisabled(
    async (context) => {
      await updateDoc(
        doc(
          context.firestore(),
          "groups",
          groupId,
          "messages",
          messageId,
        ),
        {
          isDeleted: true,
          deletedAt: new Date(),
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
    getMetadata(
      imageRef(owner),
    ),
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
