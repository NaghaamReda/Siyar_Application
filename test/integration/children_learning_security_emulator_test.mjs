// test/integration/children_learning_security_emulator_test.mjs
// Authoritative security boundary and data integration verification suite for
// Children's Learning (تعلم الأطفال) against the Firebase Emulator Suite.

import assert from 'node:assert/strict';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';

const PROJECT_ID = 'siyar-sahaba';
const AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
const FUNCTIONS_EMULATOR_HOST = process.env.FUNCTIONS_EMULATOR_HOST || '127.0.0.1:5001';

process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_EMULATOR_HOST;
process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_EMULATOR_HOST;

console.log(`\n======================================================`);
console.log(`Starting Children's Learning Security & Data Integration Tests`);
console.log(`Auth Emulator: http://${AUTH_EMULATOR_HOST}`);
console.log(`Firestore Emulator: http://${FIRESTORE_EMULATOR_HOST}`);
console.log(`Functions Emulator: http://${FUNCTIONS_EMULATOR_HOST}`);
console.log(`Project ID: ${PROJECT_ID}`);
console.log(`======================================================\n`);

admin.initializeApp({ projectId: PROJECT_ID });
const auth = admin.auth();
const db = admin.firestore();

const API_KEY = 'fake-api-key';
const AUTH_URL = `http://${AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1`;
const FIRESTORE_REST = `http://${FIRESTORE_EMULATOR_HOST}/v1/projects/${PROJECT_ID}/databases/(default)/documents`;
const FUNCTIONS_CALLABLE_URL = `http://${FUNCTIONS_EMULATOR_HOST}/${PROJECT_ID}/me-central1`;

// Helper: Create an auth user on the emulator and return idToken & uid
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

async function runChildrenLearningSecurityTests() {
  let passedCount = 0;

  console.log('[SETUP] Provisioning test actors on Auth Emulator...');
  const regularUserA = await createAuthUser(`child_a_${Date.now()}@siyar.local`, 'Password123!', false);
  const regularUserB = await createAuthUser(`child_b_${Date.now()}@siyar.local`, 'Password123!', false);
  const adminActor = await createAuthUser(`learning_admin_${Date.now()}@siyar.local`, 'Password123!', true);
  console.log(`  ✓ Regular User A UID: ${regularUserA.uid}`);
  console.log(`  ✓ Regular User B UID: ${regularUserB.uid}`);
  console.log(`  ✓ Admin UID: ${adminActor.uid}`);

  // Seed deterministic test fixtures via Admin SDK
  console.log('\n[SETUP] Seeding initial test fixtures via Admin SDK...');
  await db.collection('children_learning_categories').doc('active-cat-1').set({
    id: 'active-cat-1',
    name: 'قصص القرآن',
    description: 'قصص وعبر من القرآن الكريم',
    sortOrder: 1,
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await db.collection('children_learning_categories').doc('inactive-cat-1').set({
    id: 'inactive-cat-1',
    name: 'فئة معطلة',
    description: 'تحت المراجعة',
    sortOrder: 99,
    isActive: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await db.collection('children_learning_lessons').doc('published-lesson-1').set({
    id: 'published-lesson-1',
    title: 'قصة أصحاب الفيل',
    description: 'درس ممتع للأطفال',
    categoryId: 'active-cat-1',
    ageMin: 5,
    ageMax: 10,
    youtubeVideoId: 'dQw4w9WgXcQ',
    youtubeUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
    thumbnailUrl: 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
    durationSeconds: 300,
    sortOrder: 1,
    isPublished: true,
    quizId: 'quiz-lesson-1',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await db.collection('children_learning_lessons').doc('draft-lesson-1').set({
    id: 'draft-lesson-1',
    title: 'مسودة درس غير منشور',
    description: 'قيد الإعداد',
    categoryId: 'active-cat-1',
    ageMin: 6,
    ageMax: 12,
    youtubeVideoId: 'dQw4w9WgXcQ',
    thumbnailUrl: 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
    durationSeconds: 240,
    sortOrder: 2,
    isPublished: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Quiz fixture with public question and protected answer key
  await db.collection('children_learning_quizzes').doc('quiz-lesson-1').set({
    id: 'quiz-lesson-1',
    lessonId: 'published-lesson-1',
    title: 'اختبار قصة أصحاب الفيل',
    passingScore: 70,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Public question (no correctChoiceIndex in public doc)
  await db
    .collection('children_learning_quizzes')
    .doc('quiz-lesson-1')
    .collection('questions')
    .doc('q1')
    .set({
      id: 'q1',
      quizId: 'quiz-lesson-1',
      questionText: 'من هو قائد جيش الفيل؟',
      choices: ['أبرهة الحبشي', 'فرعون', 'النمرود', 'قارون'],
      explanation: 'قائد جيش الفيل هو أبرهة الأشرم الحبشي.',
      sortOrder: 1,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

  // Protected answer key
  await db
    .collection('children_learning_quizzes')
    .doc('quiz-lesson-1')
    .collection('answers')
    .doc('q1')
    .set({
      questionId: 'q1',
      correctChoiceIndex: 0,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

  console.log('  ✓ Deterministic fixtures seeded.');

  // ============================================================================
  // CATEGORY TESTS
  // ============================================================================

  // TEST 1: Anonymous can read active category
  console.log('\n[TEST 1] Anonymous can read active category -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_categories/active-cat-1`);
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    const body = await res.json();
    assert.equal(body.fields.name.stringValue, 'قصص القرآن');
    console.log('  ✓ Verified: Anonymous successfully read active category.');
    passedCount++;
  }

  // TEST 2: Inactive category is protected from anonymous read
  console.log('\n[TEST 2] Anonymous attempting to read inactive category -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_categories/inactive-cat-1`);
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Inactive category is hidden from anonymous users.');
    passedCount++;
  }

  // TEST 3: Non-admin cannot create category
  console.log('\n[TEST 3] Non-admin attempting to create category -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_categories/unauthorized-cat`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          id: { stringValue: 'unauthorized-cat' },
          name: { stringValue: 'فئة غير مصرح بها' },
          sortOrder: { integerValue: '10' },
          isActive: { booleanValue: true },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin cannot create categories.');
    passedCount++;
  }

  // TEST 4: Non-admin cannot edit category
  console.log('\n[TEST 4] Non-admin attempting to edit category -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_categories/active-cat-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'اسم معدل غير مصرح' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin cannot edit categories.');
    passedCount++;
  }

  // TEST 5: Admin can create category
  console.log('\n[TEST 5] Admin creating category -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_categories/admin-cat-2`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          id: { stringValue: 'admin-cat-2' },
          name: { stringValue: 'قصص الصحابة للأطفال' },
          description: { stringValue: 'بطولات وسير الصحابة' },
          sortOrder: { integerValue: '2' },
          isActive: { booleanValue: true },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Admin created category successfully.');
    passedCount++;
  }

  // TEST 6: Admin can edit category
  console.log('\n[TEST 6] Admin editing category -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_categories/admin-cat-2`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          description: { stringValue: 'وصف محدث من الإدارة' },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Admin edited category successfully.');
    passedCount++;
  }

  // ============================================================================
  // LESSON TESTS
  // ============================================================================

  // TEST 7: Anonymous can read published lesson
  console.log('\n[TEST 7] Anonymous can read published lesson -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_lessons/published-lesson-1`);
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    const body = await res.json();
    assert.equal(body.fields.title.stringValue, 'قصة أصحاب الفيل');
    console.log('  ✓ Verified: Anonymous successfully read published lesson.');
    passedCount++;
  }

  // TEST 8: Unpublished lesson is protected from anonymous read
  console.log('\n[TEST 8] Anonymous reading unpublished lesson -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_lessons/draft-lesson-1`);
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Unpublished lesson is protected from non-admin.');
    passedCount++;
  }

  // TEST 9: Non-admin cannot create lesson
  console.log('\n[TEST 9] Non-admin attempting to create lesson -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_lessons/unauthorized-lesson`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          title: { stringValue: 'درس غير مصرح به' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin cannot create lessons.');
    passedCount++;
  }

  // TEST 10: Non-admin cannot edit lesson
  console.log('\n[TEST 10] Non-admin attempting to edit lesson -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_lessons/published-lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          title: { stringValue: 'محاولة تعديل غير مصرح' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin cannot edit lessons.');
    passedCount++;
  }

  // TEST 11: Admin can create and publish lesson
  console.log('\n[TEST 11] Admin creating and publishing lesson -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_lessons/admin-lesson-new`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          id: { stringValue: 'admin-lesson-new' },
          title: { stringValue: 'سيدنا يونس عليه السلام' },
          categoryId: { stringValue: 'active-cat-1' },
          isPublished: { booleanValue: true },
          sortOrder: { integerValue: '3' },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Admin successfully created and published lesson.');
    passedCount++;
  }

  // ============================================================================
  // QUIZ & ANSWER KEY PROTECTION TESTS
  // ============================================================================

  // TEST 12: Published quiz access works
  console.log('\n[TEST 12] Reading published quiz document -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/quiz-lesson-1`);
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Published quiz header is readable.');
    passedCount++;
  }

  // TEST 13: Quiz questions subcollection is readable by authenticated/anonymous user
  console.log('\n[TEST 13] Reading quiz question -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/quiz-lesson-1/questions/q1`, {
      headers: {
        Authorization: `Bearer ${regularUserA.token}`,
      },
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    const body = await res.json();
    assert.equal(body.fields.questionText.stringValue, 'من هو قائد جيش الفيل؟');
    console.log('  ✓ Verified: Quiz question is readable by client.');
    passedCount++;
  }

  // TEST 14: Answer key in 'answers' subcollection MUST NOT BE EXPOSED TO CLIENT READ (403)
  console.log('\n[TEST 14] Client attempting to read answer key from /answers/q1 -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/quiz-lesson-1/answers/q1`, {
      headers: {
        Authorization: `Bearer ${regularUserA.token}`,
      },
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden for answer key read, got ${res.status}`);
    console.log('  ✓ Verified: Answer key is strictly hidden from clients by Firestore Security Rules.');
    passedCount++;
  }

  // TEST 15: Admin CAN read answer key
  console.log('\n[TEST 15] Admin reading answer key -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/quiz-lesson-1/answers/q1`, {
      headers: {
        Authorization: `Bearer ${adminActor.token}`,
      },
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    const body = await res.json();
    assert.equal(body.fields.correctChoiceIndex.integerValue, '0');
    console.log('  ✓ Verified: Admin can access authoritative answer keys.');
    passedCount++;
  }

  // TEST 16: Non-admin cannot modify quiz
  console.log('\n[TEST 16] Non-admin attempting to modify quiz -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/quiz-lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          title: { stringValue: 'اختبار معدل' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin cannot modify quizzes.');
    passedCount++;
  }

  // ============================================================================
  // USER LEARNING PROGRESS TESTS
  // ============================================================================

  // TEST 17: Authenticated user can create own progress
  console.log('\n[TEST 17] User A creating own learning progress -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${regularUserA.uid}/learning_progress/published-lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: regularUserA.uid },
          lessonId: { stringValue: 'published-lesson-1' },
          watched: { booleanValue: true },
          quizStarted: { booleanValue: false },
          quizCompleted: { booleanValue: false },
          bestScore: { integerValue: '0' },
          latestScore: { integerValue: '0' },
          attemptsCount: { integerValue: '0' },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: User A created own progress.');
    passedCount++;
  }

  // TEST 18: Authenticated user can read own progress
  console.log('\n[TEST 18] User A reading own progress -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${regularUserA.uid}/learning_progress/published-lesson-1`, {
      headers: {
        Authorization: `Bearer ${regularUserA.token}`,
      },
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    const body = await res.json();
    assert.equal(body.fields.watched.booleanValue, true);
    console.log('  ✓ Verified: User A read own progress.');
    passedCount++;
  }

  // TEST 19: User B CANNOT read User A's progress
  console.log('\n[TEST 19] User B attempting to read User A\'s progress -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${regularUserA.uid}/learning_progress/published-lesson-1`, {
      headers: {
        Authorization: `Bearer ${regularUserB.token}`,
      },
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Cross-user progress read was blocked.');
    passedCount++;
  }

  // TEST 20: User B CANNOT write to User A's progress
  console.log('\n[TEST 20] User B attempting to overwrite User A\'s progress -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${regularUserA.uid}/learning_progress/published-lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserB.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: regularUserA.uid },
          lessonId: { stringValue: 'published-lesson-1' },
          watched: { booleanValue: false },
          bestScore: { integerValue: '0' },
          attemptsCount: { integerValue: '0' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Cross-user progress write was blocked.');
    passedCount++;
  }

  // TEST 21: Anonymous user cannot write progress
  console.log('\n[TEST 21] Anonymous user attempting write to learning_progress -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${regularUserA.uid}/learning_progress/published-lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          watched: { booleanValue: true },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Anonymous write was blocked.');
    passedCount++;
  }

  // ============================================================================
  // AUDIT LOG TESTS
  // ============================================================================

  // TEST 22: Admin mutation produces expected audit record in 'audit_logs'
  console.log('\n[TEST 22] Admin creates audit log for learning category mutation -> MUST SUCCEED (200)');
  {
    const logId = `audit_${Date.now()}`;
    const res = await fetch(`${FIRESTORE_REST}/audit_logs/${logId}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          actorUid: { stringValue: adminActor.uid },
          action: { stringValue: 'CREATE_CHILDREN_CATEGORY' },
          targetCollection: { stringValue: 'children_learning_categories' },
          entityId: { stringValue: 'admin-cat-2' },
          timestamp: { timestampValue: new Date().toISOString() },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Admin recorded audit log with allowed targetCollection.');
    passedCount++;
  }

  // TEST 23: Non-admin cannot fabricate admin audit record
  console.log('\n[TEST 23] Non-admin attempting to create audit log -> MUST BE REJECTED (403)');
  {
    const logId = `fake_audit_${Date.now()}`;
    const res = await fetch(`${FIRESTORE_REST}/audit_logs/${logId}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          actorUid: { stringValue: regularUserA.uid },
          action: { stringValue: 'TAMPER_AUDIT' },
          targetCollection: { stringValue: 'children_learning_categories' },
          entityId: { stringValue: 'admin-cat-2' },
          timestamp: { timestampValue: new Date().toISOString() },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin fabrication of audit log was blocked.');
    passedCount++;
  }

  // ============================================================================
  // DATA INTEGRITY TESTS
  // ============================================================================

  // TEST 24: Malformed progress payload (invalid bestScore range > 100) -> MUST BE REJECTED (403)
  console.log('\n[TEST 24] User submitting malformed progress (bestScore: 200) -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${regularUserA.uid}/learning_progress/published-lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: regularUserA.uid },
          lessonId: { stringValue: 'published-lesson-1' },
          watched: { booleanValue: true },
          bestScore: { integerValue: '200' }, // Invalid > 100
          attemptsCount: { integerValue: '1' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden for score > 100, got ${res.status}`);
    console.log('  ✓ Verified: Out-of-bounds score was rejected by security rules.');
    passedCount++;
  }

  // TEST 25: Payload userId mismatch with document path -> MUST BE REJECTED (403)
  console.log('\n[TEST 25] User submitting mismatched userId in payload -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/users/${regularUserA.uid}/learning_progress/published-lesson-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserA.token}`,
      },
      body: JSON.stringify({
        fields: {
          userId: { stringValue: regularUserB.uid }, // Mismatched!
          lessonId: { stringValue: 'published-lesson-1' },
          watched: { booleanValue: true },
          bestScore: { integerValue: '80' },
          attemptsCount: { integerValue: '1' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden for mismatched userId, got ${res.status}`);
    console.log('  ✓ Verified: Mismatched userId payload was rejected.');
    passedCount++;
  }

  // ============================================================================
  // AUTHORITATIVE CALLABLE SCORING & INTEGRITY TESTS (submitQuizAnswers)
  // ============================================================================

  // TEST 26: Unauthenticated submission attempt -> MUST BE REJECTED (401)
  console.log('\n[TEST 26] Unauthenticated user calling submitQuizAnswers -> MUST BE REJECTED (401)');
  {
    const res = await fetch(`${FUNCTIONS_CALLABLE_URL}/submitQuizAnswers`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        data: {
          quizId: 'quiz-lesson-1',
          lessonId: 'published-lesson-1',
          answers: { q1: 0 },
        },
      }),
    });
    assert.equal(res.status, 401, `Expected 401 Unauthenticated, got ${res.status}`);
    console.log('  ✓ Verified: Unauthenticated quiz submission was blocked.');
    passedCount++;
  }

  // TEST 27: Calling submitQuizAnswers before video completion -> MUST BE REJECTED (400 FAILED_PRECONDITION)
  console.log('\n[TEST 27] Calling submitQuizAnswers before video completion -> MUST BE REJECTED (400)');
  {
    const res = await fetch(`${FUNCTIONS_CALLABLE_URL}/submitQuizAnswers`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserB.token}`,
      },
      body: JSON.stringify({
        data: {
          quizId: 'quiz-lesson-1',
          lessonId: 'published-lesson-1',
          answers: { q1: 0 },
        },
      }),
    });
    assert.equal(res.status, 400, `Expected 400 Bad Request / Precondition, got ${res.status}`);
    const body = await res.json();
    assert.equal(body.error?.status, 'FAILED_PRECONDITION');
    console.log('  ✓ Verified: Incomplete lesson video prevents quiz submission.');
    passedCount++;
  }

  // TEST 28: Authenticated user completing video then submitting answers -> MUST SUCCEED (200)
  console.log('\n[TEST 28] Authenticated user submitting answers for completed video -> MUST SUCCEED (200)');
  {
    // 1. Mark video completed for User B
    await db
      .collection('users')
      .doc(regularUserB.uid)
      .collection('learning_progress')
      .doc('published-lesson-1')
      .set({
        lessonId: 'published-lesson-1',
        isVideoCompleted: true,
        videoCompletedAt: admin.firestore.FieldValue.serverTimestamp(),
        quizStarted: false,
        quizCompleted: false,
        bestScore: 0,
        attemptsCount: 0,
      });

    // 2. Submit correct answer for q1 (correctChoiceIndex: 0)
    const res = await fetch(`${FUNCTIONS_CALLABLE_URL}/submitQuizAnswers`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserB.token}`,
      },
      body: JSON.stringify({
        data: {
          quizId: 'quiz-lesson-1',
          lessonId: 'published-lesson-1',
          answers: { q1: 0 },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK from submitQuizAnswers, got ${res.status}`);
    const body = await res.json();
    const result = body.result;

    assert.equal(result.score, 1, 'Expected score of 1');
    assert.equal(result.totalQuestions, 1, 'Expected 1 total question');
    assert.equal(result.percentage, 100, 'Expected 100%');
    assert.equal(result.bestScore, 1, 'Expected bestScore of 1');
    assert.equal(result.attemptsCount, 1, 'Expected attemptsCount of 1');

    // Verify Firestore progress document was authoritatively updated
    const progressDoc = await db
      .collection('users')
      .doc(regularUserB.uid)
      .collection('learning_progress')
      .doc('published-lesson-1')
      .get();
    const progressData = progressDoc.data();
    assert.equal(progressData.quizCompleted, true);
    assert.equal(progressData.latestScore, 1);
    assert.equal(progressData.bestScore, 1);
    assert.equal(progressData.attemptsCount, 1);

    console.log('  ✓ Verified: Server scored quiz authoritatively and updated progress.');
    passedCount++;
  }

  // TEST 29: Subsequent attempt preserves monotonic bestScore -> MUST SUCCEED (200)
  console.log('\n[TEST 29] Subsequent attempt with lower score preserves monotonic bestScore -> MUST SUCCEED (200)');
  {
    // Submit wrong answer (choice: 1 instead of correct choice 0)
    const res = await fetch(`${FUNCTIONS_CALLABLE_URL}/submitQuizAnswers`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserB.token}`,
      },
      body: JSON.stringify({
        data: {
          quizId: 'quiz-lesson-1',
          lessonId: 'published-lesson-1',
          answers: { q1: 1 },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    const body = await res.json();
    const result = body.result;

    assert.equal(result.score, 0, 'Expected score of 0 for wrong answer');
    assert.equal(result.bestScore, 1, 'Monotonic bestScore must remain 1');
    assert.equal(result.attemptsCount, 2, 'Attempts count must increment to 2');

    const progressDoc = await db
      .collection('users')
      .doc(regularUserB.uid)
      .collection('learning_progress')
      .doc('published-lesson-1')
      .get();
    const progressData = progressDoc.data();
    assert.equal(progressData.latestScore, 0);
    assert.equal(progressData.bestScore, 1); // Preserved monotonic bestScore
    assert.equal(progressData.attemptsCount, 2);

    console.log('  ✓ Verified: Monotonic bestScore preserved and attemptsCount incremented.');
    passedCount++;
  }

  // TEST 30: Idempotent quiz submission with same submissionId -> MUST SUCCEED (200) without incrementing attemptsCount
  console.log('\n[TEST 30] Idempotent quiz submission with same submissionId -> MUST SUCCEED (200) without incrementing attemptsCount');
  {
    const submissionId = 'sub-idempotent-test-123';
    // First submission
    const res1 = await fetch(`${FUNCTIONS_CALLABLE_URL}/submitQuizAnswers`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserB.token}`,
      },
      body: JSON.stringify({
        data: {
          quizId: 'quiz-lesson-1',
          lessonId: 'published-lesson-1',
          answers: { q1: 0 },
          submissionId,
        },
      }),
    });
    assert.equal(res1.status, 200, `Expected 200 OK, got ${res1.status}`);
    const body1 = await res1.json();
    const attemptsBefore = body1.result.attemptsCount;

    // Retry with EXACT SAME submissionId
    const res2 = await fetch(`${FUNCTIONS_CALLABLE_URL}/submitQuizAnswers`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${regularUserB.token}`,
      },
      body: JSON.stringify({
        data: {
          quizId: 'quiz-lesson-1',
          lessonId: 'published-lesson-1',
          answers: { q1: 0 },
          submissionId,
        },
      }),
    });
    assert.equal(res2.status, 200, `Expected 200 OK, got ${res2.status}`);
    const body2 = await res2.json();
    assert.equal(body2.result.score, body1.result.score, 'Replay must return identical score');
    assert.equal(body2.result.attemptsCount, attemptsBefore, 'Replay must NOT increment attemptsCount');

    console.log('  ✓ Verified: submissionId idempotency prevents duplicate evaluation and counter inflation.');
    passedCount++;
  }

  // TEST 31: Regular user writes valid learning achievement -> MUST SUCCEED (200)
  console.log('\n[TEST 31] Regular user writes to valid learning achievement document -> MUST SUCCEED (200)');
  {
    const res = await fetch(
      `${FIRESTORE_REST}/users/${regularUserB.uid}/achievements/learning_lesson_first`,
      {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${regularUserB.token}`,
        },
        body: JSON.stringify({
          fields: {
            achievementId: { stringValue: 'learning_lesson_first' },
            isUnlocked: { booleanValue: true },
            unlockedAt: { timestampValue: new Date().toISOString() },
            progressValue: { integerValue: 1 },
            targetValue: { integerValue: 1 },
            group: { stringValue: 'learning' },
          },
        }),
      }
    );
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Allowed writing to whitelisted learning achievement.');
    passedCount++;
  }

  // TEST 32: Regular user writes to unauthorized achievement ID -> MUST FAIL (403)
  console.log('\n[TEST 32] Regular user writes to unauthorized achievement ID -> MUST FAIL (403)');
  {
    const res = await fetch(
      `${FIRESTORE_REST}/users/${regularUserB.uid}/achievements/unauthorized_badge_hack`,
      {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${regularUserB.token}`,
        },
        body: JSON.stringify({
          fields: {
            achievementId: { stringValue: 'unauthorized_badge_hack' },
            isUnlocked: { booleanValue: true },
            unlockedAt: { timestampValue: new Date().toISOString() },
            progressValue: { integerValue: 10 },
            targetValue: { integerValue: 10 },
          },
        }),
      }
    );
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Rejected write to non-whitelisted achievement ID.');
    passedCount++;
  }

  // TEST 33: User A writes to User B achievement -> MUST FAIL (403)
  console.log('\n[TEST 33] Cross-user achievement write attempt (User A writing to User B) -> MUST FAIL (403)');
  {
    const res = await fetch(
      `${FIRESTORE_REST}/users/${regularUserB.uid}/achievements/learning_lesson_first`,
      {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${regularUserA.token}`,
        },
        body: JSON.stringify({
          fields: {
            achievementId: { stringValue: 'learning_lesson_first' },
            isUnlocked: { booleanValue: true },
            unlockedAt: { timestampValue: new Date().toISOString() },
            progressValue: { integerValue: 1 },
            targetValue: { integerValue: 1 },
          },
        }),
      }
    );
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: User isolation enforced on achievement subcollection.');
    passedCount++;
  }

  console.log('\n======================================================');
  console.log(`Children's Learning Security Emulator Tests: ALL ${passedCount}/33 PASSED`);
  console.log('======================================================\n');
}

runChildrenLearningSecurityTests()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('Test failure:', err);
    process.exit(1);
  });
