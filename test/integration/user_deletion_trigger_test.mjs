// test/integration/user_deletion_trigger_test.mjs
// Integration test suite validating the Cloud Functions 2nd Gen onUserDeleted trigger.
// Verifies user deletion event handling, recursive cleanup of user documents/subcollections,
// isolation of unrelated users, and protection of shared/historical story content.

import assert from 'node:assert/strict';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';

const PROJECT_ID = 'siyar-sahaba';
const AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';

process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_EMULATOR_HOST;
process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_EMULATOR_HOST;

console.log(`\n======================================================`);
console.log(`Starting 2nd Gen onUserDeleted Trigger Integration Test`);
console.log(`Auth Emulator: http://${AUTH_EMULATOR_HOST}`);
console.log(`Firestore Emulator: http://${FIRESTORE_EMULATOR_HOST}`);
console.log(`Project ID: ${PROJECT_ID}`);
console.log(`======================================================\n`);

if (!admin.apps.length) {
  admin.initializeApp({ projectId: PROJECT_ID });
}
const auth = admin.auth();
const db = admin.firestore();

const API_KEY = 'fake-api-key';
const AUTH_URL = `http://${AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1`;

async function createAuthUser(email, password) {
  const res = await fetch(`${AUTH_URL}/accounts:signUp?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  assert.strictEqual(res.status, 200, `Sign-up must succeed for ${email}`);
  const data = await res.json();
  return { uid: data.localId, email };
}

async function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function runTests() {
  let passedCount = 0;

  // 1. Provision deleted user and unrelated user
  console.log('[SETUP] Provisioning test users...');
  const deletedUser = await createAuthUser(`delete.me.${Date.now()}@siyar-test.org`, 'Pass123456!');
  const unrelatedUser = await createAuthUser(`unrelated.${Date.now()}@siyar-test.org`, 'Pass123456!');
  console.log(`  -> Target Deleted User UID: ${deletedUser.uid}`);
  console.log(`  -> Unrelated User UID: ${unrelatedUser.uid}`);

  // 2. Populate Firestore data for both users and a shared historical story
  console.log('\n[SETUP] Seeding Firestore document trees and shared story...');
  const deletedUserDocRef = db.collection('users').doc(deletedUser.uid);
  await deletedUserDocRef.set({
    uid: deletedUser.uid,
    email: deletedUser.email,
    displayName: 'User To Be Deleted',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  const progressRef = deletedUserDocRef.collection('progress').doc('story-abu-bakr');
  await progressRef.set({ storyId: 'story-abu-bakr', progress: 1.0, completed: true });

  const bookmarkRef = deletedUserDocRef.collection('bookmarks').doc('story-umar');
  await bookmarkRef.set({ storyId: 'story-umar', bookmarkedAt: admin.firestore.FieldValue.serverTimestamp() });

  const achievementRef = deletedUserDocRef.collection('achievements').doc('ach-first-story');
  await achievementRef.set({ achievementId: 'ach-first-story', unlocked: true });

  // Unrelated user data
  const unrelatedUserDocRef = db.collection('users').doc(unrelatedUser.uid);
  await unrelatedUserDocRef.set({
    uid: unrelatedUser.uid,
    email: unrelatedUser.email,
    displayName: 'Unrelated Active User',
  });
  const unrelatedProgressRef = unrelatedUserDocRef.collection('progress').doc('story-uthman');
  await unrelatedProgressRef.set({ storyId: 'story-uthman', progress: 0.5 });

  // Shared / Historical story document
  const sharedStoryRef = db.collection('stories').doc('story-abu-bakr');
  await sharedStoryRef.set({
    id: 'story-abu-bakr',
    title: 'أبو بكر الصديق رضي الله عنه',
    historicalContentIntact: true,
  });

  // Verify seeds exist
  assert.strictEqual((await deletedUserDocRef.get()).exists, true);
  assert.strictEqual((await progressRef.get()).exists, true);
  assert.strictEqual((await bookmarkRef.get()).exists, true);
  assert.strictEqual((await achievementRef.get()).exists, true);
  assert.strictEqual((await unrelatedUserDocRef.get()).exists, true);
  assert.strictEqual((await unrelatedProgressRef.get()).exists, true);
  assert.strictEqual((await sharedStoryRef.get()).exists, true);
  console.log('  -> Seeded: Deleted user doc + subcollections, unrelated user, shared story');

  // 3. Delete target user from Firebase Auth
  console.log('\n[TEST 1] Triggering user deletion from Firebase Auth...');
  await auth.deleteUser(deletedUser.uid);
  console.log('  -> Deleted user from Firebase Auth');

  // 4. Poll for onUserDeleted trigger completion (with retry)
  console.log('\n[TEST 2] Verifying onUserDeleted background trigger execution...');
  let cleanedUp = false;
  for (let attempt = 0; attempt < 30; attempt++) {
    await sleep(500);
    const snap = await deletedUserDocRef.get();
    if (!snap.exists) {
      cleanedUp = true;
      break;
    }
  }
  assert.strictEqual(cleanedUp, true, 'User document /users/{uid} must be deleted by onUserDeleted trigger');
  console.log('  ✓ Verified: /users/{deletedUid} was completely removed.');
  passedCount++;

  // 5. Verify subcollection recursive cleanup
  console.log('\n[TEST 3] Verifying recursive subcollection cleanup...');
  const progressSnap = await progressRef.get();
  assert.strictEqual(progressSnap.exists, false, 'progress subcollection must be recursively deleted');
  const bookmarkSnap = await bookmarkRef.get();
  assert.strictEqual(bookmarkSnap.exists, false, 'bookmarks subcollection must be recursively deleted');
  const achievementSnap = await achievementRef.get();
  assert.strictEqual(achievementSnap.exists, false, 'achievements subcollection must be recursively deleted');
  console.log('  ✓ Verified: All subcollections (progress, bookmarks, achievements) recursively deleted.');
  passedCount++;

  // 6. Verify unrelated user is untouched
  console.log('\n[TEST 4] Verifying unrelated user isolation...');
  const unrelatedSnap = await unrelatedUserDocRef.get();
  assert.strictEqual(unrelatedSnap.exists, true, 'Unrelated user document must remain untouched');
  const unrelatedProgressSnap = await unrelatedProgressRef.get();
  assert.strictEqual(unrelatedProgressSnap.exists, true, 'Unrelated user subcollection must remain untouched');
  console.log('  ✓ Verified: Unrelated user documents and subcollections completely intact.');
  passedCount++;

  // 7. Verify shared / historical content is untouched
  console.log('\n[TEST 5] Verifying historical story data protection...');
  const storySnap = await sharedStoryRef.get();
  assert.strictEqual(storySnap.exists, true, 'Shared / historical story document must remain untouched');
  assert.strictEqual(storySnap.data()?.historicalContentIntact, true);
  console.log('  ✓ Verified: Shared/historical story document completely untouched.');
  passedCount++;

  console.log(`\n======================================================`);
  console.log(`ALL ${passedCount}/4 onUserDeleted TRIGGER VERIFICATIONS PASSED!`);
  console.log(`======================================================\n`);
}

runTests().catch((err) => {
  console.error('\n❌ onUserDeleted TRIGGER TEST FAILURE:', err);
  process.exit(1);
});
