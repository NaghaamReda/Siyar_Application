// test/integration/step_5f_security_emulator_test.mjs
// Phase 6 Comprehensive Security Test for Step 5F Learning Progress Re-QA

import assert from 'node:assert/strict';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';

const PROJECT_ID = 'siyar-sahaba';
const AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';

process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_EMULATOR_HOST;
process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_EMULATOR_HOST;

console.log(`\n======================================================`);
console.log(`Step 5F Firestore Security Emulator Test Suite`);
console.log(`Auth Emulator: http://${AUTH_EMULATOR_HOST}`);
console.log(`Firestore Emulator: http://${FIRESTORE_EMULATOR_HOST}`);
console.log(`Project ID: ${PROJECT_ID}`);
console.log(`======================================================\n`);

admin.initializeApp({ projectId: PROJECT_ID });
const auth = admin.auth();
const db = admin.firestore();

const API_KEY = 'fake-api-key';
const AUTH_URL = `http://${AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1`;
const FIRESTORE_REST = `http://${FIRESTORE_EMULATOR_HOST}/v1/projects/${PROJECT_ID}/databases/(default)/documents`;

async function createAuthUser(email, password, isAdmin = false) {
  const res = await fetch(`${AUTH_URL}/accounts:signUp?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  const data = await res.json();
  const uid = data.localId;

  if (isAdmin) {
    await auth.setCustomUserClaims(uid, { admin: true });
    const refreshRes = await fetch(`${AUTH_URL}/accounts:signInWithPassword?key=${API_KEY}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    });
    const refreshedData = await refreshRes.json();
    return { uid, token: refreshedData.idToken, email };
  }

  return { uid, token: data.idToken, email };
}

async function createAnonymousUser() {
  const res = await fetch(`${AUTH_URL}/accounts:signUp?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ returnSecureToken: true }),
  });
  const data = await res.json();
  return { uid: data.localId, token: data.idToken };
}

async function runStep5FTests() {
  console.log('[SETUP] Provisioning actors...');
  const userA = await createAuthUser(`usera_${Date.now()}@siyar.local`, 'Password123!', false);
  const userB = await createAuthUser(`userb_${Date.now()}@siyar.local`, 'Password123!', false);
  const anonUser = await createAnonymousUser();
  const adminUser = await createAuthUser(`admin_${Date.now()}@siyar.local`, 'Password123!', true);

  console.log(`  ✓ User A: ${userA.uid}`);
  console.log(`  ✓ User B: ${userB.uid}`);
  console.log(`  ✓ Anonymous User: ${anonUser.uid}`);
  console.log(`  ✓ Admin: ${adminUser.uid}`);

  // Seed fixtures
  console.log('\n[SETUP] Seeding quiz fixtures via Admin SDK...');
  await db.collection('children_learning_quizzes').doc('test-quiz-1').set({
    title: 'اختبار تجريبي',
  });
  await db.collection('children_learning_quizzes').doc('test-quiz-1').collection('questions').doc('q1').set({
    prompt: 'سؤال تجريبي',
    options: ['خيار 1', 'خيار 2'],
  });
  await db.collection('children_learning_quizzes').doc('test-quiz-1').collection('answers').doc('q1').set({
    correctChoiceIndex: 1,
    explanation: 'تفسير الإجابة الصحيحة',
  });

  // Seed historical content fixtures
  await db.collection('stories').doc('story-test-1').set({
    name: 'أبو بكر الصديق',
    isPublished: true,
  });

  let passCount = 0;

  // 1. Authenticated user can create own progress (with omitted bestScore/latestScore like Flutter client)
  console.log('\n[TEST 1] Authenticated user creates own progress (video completed only, no scores) -> 200');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${userA.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: userA.uid },
          lessonId: { stringValue: 'lesson-1' },
          isVideoCompleted: { booleanValue: true },
          quizStarted: { booleanValue: false },
          quizCompleted: { booleanValue: false },
          attemptsCount: { integerValue: '0' },
          passedAttemptsCount: { integerValue: '0' },
          highScoreAttemptsCount: { integerValue: '0' },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200, got ${res.status}`);
    console.log('  ✓ PASS: User A created progress without scores.');
    passCount++;
  }

  // 2. Authenticated user can update own progress
  console.log('\n[TEST 2] Authenticated user updates own progress -> 200');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${userA.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: userA.uid },
          lessonId: { stringValue: 'lesson-1' },
          isVideoCompleted: { booleanValue: true },
          quizStarted: { booleanValue: true },
          quizCompleted: { booleanValue: false },
          attemptsCount: { integerValue: '0' },
          passedAttemptsCount: { integerValue: '0' },
          highScoreAttemptsCount: { integerValue: '0' },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200, got ${res.status}`);
    console.log('  ✓ PASS: User A updated progress.');
    passCount++;
  }

  // 3. Authenticated user can read own progress
  console.log('\n[TEST 3] Authenticated user reads own progress -> 200');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      headers: { Authorization: `Bearer ${userA.token}` },
    });
    assert.equal(res.status, 200, `Expected 200, got ${res.status}`);
    const data = await res.json();
    assert.equal(data.fields.isVideoCompleted.booleanValue, true);
    console.log('  ✓ PASS: User A read own progress.');
    passCount++;
  }

  // 4. Authenticated user CANNOT read another user's progress
  console.log('\n[TEST 4] User B attempts reading User A\'s progress -> 403');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      headers: { Authorization: `Bearer ${userB.token}` },
    });
    assert.equal(res.status, 403, `Expected 403, got ${res.status}`);
    console.log('  ✓ PASS: User B blocked from reading User A progress.');
    passCount++;
  }

  // 5. Authenticated user CANNOT write another user's progress
  console.log('\n[TEST 5] User B attempts writing to User A\'s progress -> 403');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${userB.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: userA.uid },
          lessonId: { stringValue: 'lesson-1' },
          isVideoCompleted: { booleanValue: false },
          quizCompleted: { booleanValue: false },
          attemptsCount: { integerValue: '0' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403, got ${res.status}`);
    console.log('  ✓ PASS: User B blocked from writing User A progress.');
    passCount++;
  }

  // 6. Anonymous user can create own progress
  console.log('\n[TEST 6] Anonymous user creates own progress -> 200');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${anonUser.uid}/learning_progress/lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${anonUser.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: anonUser.uid },
          lessonId: { stringValue: 'lesson-1' },
          isVideoCompleted: { booleanValue: true },
          quizStarted: { booleanValue: false },
          quizCompleted: { booleanValue: false },
          attemptsCount: { integerValue: '0' },
          passedAttemptsCount: { integerValue: '0' },
          highScoreAttemptsCount: { integerValue: '0' },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200, got ${res.status}`);
    console.log('  ✓ PASS: Anonymous user created own progress.');
    passCount++;
  }

  // 7. Anonymous user can read own progress
  console.log('\n[TEST 7] Anonymous user reads own progress -> 200');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${anonUser.uid}/learning_progress/lesson-1`, {
      headers: { Authorization: `Bearer ${anonUser.token}` },
    });
    assert.equal(res.status, 200, `Expected 200, got ${res.status}`);
    const data = await res.json();
    assert.equal(data.fields.isVideoCompleted.booleanValue, true);
    console.log('  ✓ PASS: Anonymous user read own progress.');
    passCount++;
  }

  // 8. Anonymous user CANNOT access another UID
  console.log('\n[TEST 8] Anonymous user attempts reading User A\'s progress -> 403');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      headers: { Authorization: `Bearer ${anonUser.token}` },
    });
    assert.equal(res.status, 403, `Expected 403, got ${res.status}`);
    console.log('  ✓ PASS: Anonymous user blocked from accessing User A progress.');
    passCount++;
  }

  // 9. Completely unauthenticated request cannot access learning_progress
  console.log('\n[TEST 9] Unauthenticated request to learning_progress -> 403');
  {
    const readRes = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`);
    assert.equal(readRes.status, 403, `Expected 403, got ${readRes.status}`);

    const writeRes = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: userA.uid },
          isVideoCompleted: { booleanValue: true },
          quizCompleted: { booleanValue: false },
          attemptsCount: { integerValue: '0' },
        },
      }),
    });
    assert.equal(writeRes.status, 403, `Expected 403, got ${writeRes.status}`);
    console.log('  ✓ PASS: Unauthenticated read and write rejected.');
    passCount++;
  }

  // 10. User CANNOT read protected answer keys
  console.log('\n[TEST 10] Regular user attempts reading quiz answer keys -> 403');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/test-quiz-1/answers/q1`, {
      headers: { Authorization: `Bearer ${userA.token}` },
    });
    assert.equal(res.status, 403, `Expected 403, got ${res.status}`);
    console.log('  ✓ PASS: Answer key read blocked for regular user.');
    passCount++;
  }

  // 11. User CANNOT write protected answer keys
  console.log('\n[TEST 11] Regular user attempts writing quiz answer keys -> 403');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/test-quiz-1/answers/q1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${userA.token}`,
      },
      body: JSON.stringify({
        fields: { correctChoiceIndex: { integerValue: '0' } },
      }),
    });
    assert.equal(res.status, 403, `Expected 403, got ${res.status}`);
    console.log('  ✓ PASS: Answer key write blocked for regular user.');
    passCount++;
  }

  // 12. User CANNOT directly forge authoritative quiz score (>100 or non-int)
  console.log('\n[TEST 12] User attempts writing invalid / forged score (> 100) -> 403');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${userA.uid}/learning_progress/lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${userA.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: userA.uid },
          lessonId: { stringValue: 'lesson-1' },
          isVideoCompleted: { booleanValue: true },
          quizCompleted: { booleanValue: true },
          bestScore: { integerValue: '999' },
          attemptsCount: { integerValue: '1' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403, got ${res.status}`);
    console.log('  ✓ PASS: Out-of-bounds score (999) rejected.');
    passCount++;
  }

  // 13. Historical content access remains unchanged
  console.log('\n[TEST 13] Public can read published story -> 200');
  {
    const res = await fetch(`${FIRESTORE_REST}/stories/story-test-1`);
    assert.equal(res.status, 200, `Expected 200, got ${res.status}`);
    console.log('  ✓ PASS: Historical story readable publicly.');
    passCount++;
  }

  // 14. Admin-only mutations remain admin-only
  console.log('\n[TEST 14] Regular user attempts mutating story -> 403, Admin -> 200');
  {
    const userRes = await fetch(`${FIRESTORE_REST}/stories/story-test-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${userA.token}`,
      },
      body: JSON.stringify({
        fields: { name: { stringValue: 'تعديل غير مصرح' } },
      }),
    });
    assert.equal(userRes.status, 403, `Expected 403, got ${userRes.status}`);

    const adminRes = await fetch(`${FIRESTORE_REST}/stories/story-test-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminUser.token}`,
      },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'أبو بكر الصديق رضي الله عنه' },
          isPublished: { booleanValue: true },
        },
      }),
    });
    assert.equal(adminRes.status, 200, `Expected 200, got ${adminRes.status}`);
    console.log('  ✓ PASS: Story mutation blocked for regular user, allowed for admin.');
    passCount++;
  }

  // 15. Audit logs remain protected
  console.log('\n[TEST 15] Regular user cannot read or write audit logs -> 403');
  {
    const readRes = await fetch(`${FIRESTORE_REST}/audit_logs/log-1`, {
      headers: { Authorization: `Bearer ${userA.token}` },
    });
    assert.equal(readRes.status, 403, `Expected 403, got ${readRes.status}`);

    const writeRes = await fetch(`${FIRESTORE_REST}/audit_logs/log-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${userA.token}`,
      },
      body: JSON.stringify({
        fields: { actorUid: { stringValue: userA.uid } },
      }),
    });
    assert.equal(writeRes.status, 403, `Expected 403, got ${writeRes.status}`);
    console.log('  ✓ PASS: Audit logs protected from regular users.');
    passCount++;
  }

  console.log(`\n======================================================`);
  console.log(`ALL 15 TESTS PASSED: ${passCount} / 15`);
  console.log(`======================================================\n`);
}

runStep5FTests().catch((err) => {
  console.error('\nTest failed with error:', err);
  process.exit(1);
});
