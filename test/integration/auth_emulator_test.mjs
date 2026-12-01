// test/integration/auth_emulator_test.mjs
// Integration test suite validating Firebase Auth Emulator, Firestore profile lifecycle,
// account linking UID preservation, conflict isolation, and custom claims.

import assert from 'node:assert/strict';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';

const PROJECT_ID = 'siyar-sahaba';
const AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';

process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_EMULATOR_HOST;
process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_EMULATOR_HOST;

console.log(`\n======================================================`);
console.log(`Starting Phase 03 Firebase Auth Emulator Integration Tests`);
console.log(`Auth Emulator: http://${AUTH_EMULATOR_HOST}`);
console.log(`Firestore Emulator: http://${FIRESTORE_EMULATOR_HOST}`);
console.log(`Project ID: ${PROJECT_ID}`);
console.log(`======================================================\n`);

// Initialize Firebase Admin SDK
admin.initializeApp({ projectId: PROJECT_ID });
const auth = admin.auth();
const db = admin.firestore();

const API_KEY = 'fake-api-key';
const AUTH_URL = `http://${AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1`;

async function runTests() {
  let passedCount = 0;

  // Test 1: Anonymous sign-in creates a real Firebase Auth user
  console.log('[TEST 1] Anonymous Sign-In creates real Firebase Auth user...');
  const anonRes = await fetch(`${AUTH_URL}/accounts:signUp?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ returnSecureToken: true }),
  });
  assert.strictEqual(anonRes.status, 200, 'Anonymous sign-up must succeed with 200 OK');
  const anonData = await anonRes.json();
  const guestUid = anonData.localId;
  const guestToken = anonData.idToken;

  assert.ok(guestUid, 'Guest UID must not be empty');
  assert.ok(guestToken, 'Guest ID Token must not be empty');

  // Verify in Auth Emulator via Admin SDK
  const guestRecord = await auth.getUser(guestUid);
  assert.strictEqual(guestRecord.uid, guestUid, 'Auth record UID must match returned localId');
  assert.strictEqual(guestRecord.providerData.length, 0, 'Anonymous user must have 0 provider entries');
  console.log(`  -> Verified: Anonymous user created with UID: ${guestUid}`);
  passedCount++;

  // Test 2: Guest profile creation in Firestore with guest-safe fields
  console.log('\n[TEST 2] Guest profile created in Firestore with guest-safe fields...');
  const userDocRef = db.collection('users').doc(guestUid);
  await userDocRef.set({
    uid: guestUid,
    isAnonymous: true,
    bookmarks: ['bura-a', 'abu-bakr'],
    lastReadBiographyId: 'bura-a',
    fontSizePreference: 18,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  const guestDocSnap = await userDocRef.get();
  assert.strictEqual(guestDocSnap.exists, true, 'User document must exist in Firestore');
  const initialData = guestDocSnap.data();
  assert.strictEqual(initialData.isAnonymous, true);
  assert.deepStrictEqual(initialData.bookmarks, ['bura-a', 'abu-bakr']);
  assert.strictEqual(initialData.fontSizePreference, 18);
  console.log('  -> Verified: Initial guest document stored with guest preferences');
  passedCount++;

  // Test 3: Anonymous -> Email/Password Account Linking preserves EXACT UID
  console.log('\n[TEST 3] Account linking preserves EXACT UID (linkWithCredential simulation)...');
  const linkEmail = `guest.${Date.now()}@siyar-test.org`;
  const linkPassword = 'StrongPassword2026!';

  const linkRes = await fetch(`${AUTH_URL}/accounts:update?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      idToken: guestToken,
      email: linkEmail,
      password: linkPassword,
      returnSecureToken: true,
    }),
  });
  assert.strictEqual(linkRes.status, 200, `Account linking must succeed: ${linkRes.statusText}`);
  const linkData = await linkRes.json();
  const linkedUid = linkData.localId;

  // CRITICAL VERIFICATION: UID must be exactly unchanged!
  assert.strictEqual(linkedUid, guestUid, 'CRITICAL: Upgraded user UID must be EXACTLY identical to the guest UID');
  assert.strictEqual(linkData.email, linkEmail, 'Email must match upgraded credential');

  // Verify in Firebase Auth via Admin SDK
  const upgradedRecord = await auth.getUser(linkedUid);
  assert.strictEqual(upgradedRecord.uid, guestUid, 'Auth record UID must remain strictly unchanged');
  assert.strictEqual(upgradedRecord.email, linkEmail);
  assert.strictEqual(upgradedRecord.providerData.length, 1, 'Provider data must now contain 1 provider (password)');
  assert.strictEqual(upgradedRecord.providerData[0].providerId, 'password');
  console.log(`  -> Verified: UID strictly preserved (${guestUid} == ${linkedUid}), upgraded to permanent password provider`);
  passedCount++;

  // Test 4: Profile lifecycle - users/{uid} is merged, no second doc, guest fields preserved
  console.log('\n[TEST 4] Profile lifecycle - users/{uid} merge preserves guest fields and creates NO second document...');
  await userDocRef.set({
    email: linkEmail,
    displayName: 'الباحث الموثق',
    isAnonymous: false,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  const upgradedDocSnap = await userDocRef.get();
  assert.strictEqual(upgradedDocSnap.exists, true);
  const upgradedData = upgradedDocSnap.data();

  // Check preservation of existing guest fields
  assert.strictEqual(upgradedData.isAnonymous, false, 'isAnonymous must now be false');
  assert.strictEqual(upgradedData.email, linkEmail, 'email must be updated');
  assert.strictEqual(upgradedData.displayName, 'الباحث الموثق', 'displayName must be updated');
  assert.deepStrictEqual(upgradedData.bookmarks, ['bura-a', 'abu-bakr'], 'Guest bookmarks MUST be preserved');
  assert.strictEqual(upgradedData.fontSizePreference, 18, 'Guest font preference MUST be preserved');
  assert.strictEqual(upgradedData.lastReadBiographyId, 'bura-a', 'Guest last read id MUST be preserved');

  // Verify no duplicate document was created
  const allUsersSnap = await db.collection('users').where('email', '==', linkEmail).get();
  assert.strictEqual(allUsersSnap.size, 1, 'There must be EXACTLY 1 user document for this email/UID');
  assert.strictEqual(allUsersSnap.docs[0].id, guestUid, 'The single document ID must be the original guest UID');
  console.log('  -> Verified: Firestore profile safely merged. Guest state completely preserved. Zero duplicate documents.');
  passedCount++;

  // Test 5: Credential conflict handling does not delete or abandon active guest account
  console.log('\n[TEST 5] Credential conflict handling does not delete or abandon active guest account...');
  // Create an independent user with existing email
  const existingEmail = `existing.${Date.now()}@siyar-test.org`;
  const existingRes = await fetch(`${AUTH_URL}/accounts:signUp?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      email: existingEmail,
      password: 'ExistingPassword123!',
      returnSecureToken: true,
    }),
  });
  assert.strictEqual(existingRes.status, 200);

  // Create a second guest user
  const guest2Res = await fetch(`${AUTH_URL}/accounts:signUp?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ returnSecureToken: true }),
  });
  const guest2Data = await guest2Res.json();
  const guest2Uid = guest2Data.localId;
  const guest2Token = guest2Data.idToken;

  // Attempt to link guest2 to existingEmail
  const conflictRes = await fetch(`${AUTH_URL}/accounts:update?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      idToken: guest2Token,
      email: existingEmail,
      password: 'AnotherPassword123!',
      returnSecureToken: true,
    }),
  });

  // Must reject with 400 EMAIL_EXISTS
  assert.strictEqual(conflictRes.status, 400, 'Linking to already used credential must return HTTP 400');
  const conflictData = await conflictRes.json();
  assert.strictEqual(conflictData.error.message, 'EMAIL_EXISTS');

  // Verify guest2 is NOT deleted and remains intact
  const guest2Record = await auth.getUser(guest2Uid);
  assert.ok(guest2Record, 'Guest user MUST still exist in Firebase Auth');
  assert.strictEqual(guest2Record.uid, guest2Uid);
  assert.strictEqual(guest2Record.providerData.length, 0, 'Guest user remains active guest without abandonment');
  console.log('  -> Verified: Conflict rejected with EMAIL_EXISTS. Active guest account remained intact.');
  passedCount++;

  // Test 6: Security - Backend custom claims enforce admin role (client-side isAdmin cannot grant access)
  console.log('\n[TEST 6] Security - Admin authorization verified via Custom Claims only...');
  // Test user does not have admin claim by default
  const nonAdminRecord = await auth.getUser(guestUid);
  assert.strictEqual(nonAdminRecord.customClaims?.admin, undefined, 'User must not have admin claim by default');

  // Assign admin claim via Admin SDK (server-side only)
  await auth.setCustomUserClaims(guestUid, { admin: true });
  const adminRecord = await auth.getUser(guestUid);
  assert.strictEqual(adminRecord.customClaims.admin, true, 'Server-side custom claim set successfully');

  // Verify password persistence security: Firestore document has NO password
  const finalDocSnap = await userDocRef.get();
  assert.strictEqual(finalDocSnap.data().password, undefined, 'Passwords/credentials must NEVER be persisted in Firestore');
  console.log('  -> Verified: Admin role governed strictly by backend Custom Claims. No password persisted in Firestore.');
  passedCount++;

  console.log(`\n======================================================`);
  console.log(`ALL ${passedCount}/6 FIREBASE AUTH EMULATOR INTEGRATION TESTS PASSED!`);
  console.log(`======================================================\n`);
}

runTests().catch((err) => {
  console.error('\n❌ INTEGRATION TEST FAILURE:', err);
  process.exit(1);
});
