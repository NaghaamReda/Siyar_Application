// test/integration/firestore_data_layer_test.mjs
// Integration test suite validating Firestore data layer queries, composite indexes,
// and security boundaries against the Cloud Firestore and Auth emulators.

import assert from 'node:assert/strict';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';

const PROJECT_ID = 'siyar-sahaba';
const AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';

process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_EMULATOR_HOST;
process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_EMULATOR_HOST;

console.log(`\n======================================================`);
console.log(`Starting Phase 04 Firestore Data Layer & Security Integration Tests`);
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

// Helper to create an auth user on the emulator and return idToken & uid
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
    // Refresh token with claims
    const refreshRes = await fetch(`${AUTH_URL}/accounts:signInWithPassword?key=${API_KEY}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    });
    const refreshedData = await refreshRes.json();
    return { uid, token: refreshedData.idToken };
  }

  return { uid, token: data.idToken };
}

async function runTests() {
  let passedCount = 0;

  // 1. Seed Deterministic Test Fixtures via Admin SDK (not production migration!)
  console.log('[TEST 1] Seeding deterministic test fixtures (Sample stories & categories)...');
  const story1 = {
    id: 'abu-bakr',
    legacyId: 'abu-bakr',
    name: 'أبو بكر الصديق',
    normalizedName: 'ابو بكر الصديق',
    searchKeywords: ['ابو', 'بكر', 'الصديق'],
    medallion: 'أ',
    teaser: 'خليفة رسول الله.',
    categoryIds: ['kholafa', 'muhajir'],
    summary: 'الموجز...',
    sections: [{ title: 'إسلامه', body: 'كان أول من أسلم...' }],
    citations: [{
      rawText: '«السيرة النبوية» لابن هشام.',
      workTitle: 'السيرة النبوية',
      author: 'ابن هشام',
      refId: 'ref-01',
    }],
    sortOrder: 1,
    isPublished: true,
    version: 1,
    createdAt: admin.firestore.Timestamp.fromDate(new Date('2026-01-01T00:00:00Z')),
    updatedAt: admin.firestore.Timestamp.fromDate(new Date('2026-01-01T00:00:00Z')),
  };

  const story2 = {
    id: 'bura-a',
    legacyId: "bura'a",
    name: 'البراء بن مالك',
    normalizedName: 'البراء بن مالك',
    searchKeywords: ['البراء', 'مالك'],
    medallion: 'ب',
    teaser: 'فارس الأنصار.',
    categoryIds: ['qadah', 'ansar'],
    summary: 'الموجز...',
    sections: [{ title: 'البطولة', body: 'اقتحم حديقة الموت...' }],
    citations: [{
      rawText: '«سير أعلام النبلاء» للذهبي.',
      workTitle: 'سير أعلام النبلاء',
      author: 'الذهبي',
    }],
    sortOrder: 41,
    isPublished: true,
    version: 1,
    createdAt: admin.firestore.Timestamp.fromDate(new Date('2026-01-02T00:00:00Z')),
    updatedAt: admin.firestore.Timestamp.fromDate(new Date('2026-01-02T00:00:00Z')),
  };

  const draftStory = {
    id: 'draft-companion',
    legacyId: 'draft-companion',
    name: 'مسودة صحابي',
    normalizedName: 'مسوده صحابي',
    searchKeywords: ['مسودة'],
    medallion: 'م',
    teaser: 'مسودة لم تنشر بعد.',
    categoryIds: ['muhajir'],
    summary: 'المسودة...',
    sections: [],
    citations: [],
    sortOrder: 999,
    isPublished: false, // DRAFT / UNPUBLISHED
    version: 1,
    createdAt: admin.firestore.Timestamp.fromDate(new Date('2026-01-03T00:00:00Z')),
    updatedAt: admin.firestore.Timestamp.fromDate(new Date('2026-01-03T00:00:00Z')),
  };

  await db.collection('stories').doc('abu-bakr').set(story1);
  await db.collection('stories').doc('bura-a').set(story2);
  await db.collection('stories').doc('draft-companion').set(draftStory);

  console.log('  -> Verified: Test fixtures seeded successfully.');
  passedCount++;

  // 2. Query published stories ordered by sortOrder
  console.log('\n[TEST 2] Querying published stories ordered by sortOrder...');
  const pubSnap = await db.collection('stories')
    .where('isPublished', '==', true)
    .orderBy('sortOrder', 'asc')
    .get();

  assert.strictEqual(pubSnap.size >= 2, true, 'Must return at least 2 published stories');
  const docs = pubSnap.docs.map(d => d.data());
  assert.strictEqual(docs[0].id, 'abu-bakr');
  assert.strictEqual(docs[1].id, 'bura-a');
  assert.ok(docs[0].sortOrder < docs[1].sortOrder, 'Stories must be sorted by sortOrder ascending');
  console.log('  -> Verified: Published query with sortOrder returned correctly ordered documents.');
  passedCount++;

  // 3. Category filtering using array-contains
  console.log('\n[TEST 3] Category filtering using array-contains...');
  const kholafaSnap = await db.collection('stories')
    .where('isPublished', '==', true)
    .where('categoryIds', 'array-contains', 'kholafa')
    .get();

  assert.strictEqual(kholafaSnap.size, 1);
  assert.strictEqual(kholafaSnap.docs[0].id, 'abu-bakr');

  const ansarSnap = await db.collection('stories')
    .where('isPublished', '==', true)
    .where('categoryIds', 'array-contains', 'ansar')
    .get();

  assert.strictEqual(ansarSnap.size, 1);
  assert.strictEqual(ansarSnap.docs[0].id, 'bura-a');
  console.log('  -> Verified: Multi-category filtering via array-contains matches expected entities.');
  passedCount++;

  // 4. Delta query check (updatedAt > sinceTimestamp)
  console.log('\n[TEST 4] Delta-query check for incremental offline synchronization...');
  const sinceDate = new Date('2026-01-01T12:00:00Z');
  const deltaSnap = await db.collection('stories')
    .where('updatedAt', '>', admin.firestore.Timestamp.fromDate(sinceDate))
    .orderBy('updatedAt', 'asc')
    .get();

  // Story 1 was 2026-01-01T00:00 (before), Story 2 was 2026-01-02 (after)
  const deltaIds = deltaSnap.docs.map(d => d.id);
  assert.ok(deltaIds.includes('bura-a'), 'Delta query must include bura-a');
  assert.ok(!deltaIds.includes('abu-bakr'), 'Delta query must exclude abu-bakr (updated before sync timestamp)');
  console.log('  -> Verified: Delta query correctly filters records modified since sync checkpoint.');
  passedCount++;

  // 5. Canonical & Legacy ID lookup
  console.log('\n[TEST 5] Canonical & legacy ID lookup verification...');
  const canonicalDoc = await db.collection('stories').doc('bura-a').get();
  assert.strictEqual(canonicalDoc.exists, true);
  assert.strictEqual(canonicalDoc.data().id, 'bura-a');
  assert.strictEqual(canonicalDoc.data().legacyId, "bura'a");

  const legacyQuery = await db.collection('stories').where('legacyId', '==', "bura'a").get();
  assert.strictEqual(legacyQuery.size, 1);
  assert.strictEqual(legacyQuery.docs[0].id, 'bura-a');
  console.log('  -> Verified: Canonical ID (bura-a) and legacy alias (bura\'a) both resolve accurately.');
  passedCount++;

  // 6. Security Boundary: Public read published vs unpublished
  console.log('\n[TEST 6] Security: World read for published stories vs protected draft stories...');
  // Read published story without auth token (Public)
  const pubReadRes = await fetch(`${FIRESTORE_REST}/stories/abu-bakr`);
  assert.strictEqual(pubReadRes.status, 200, 'Public read of published story must succeed');

  // Attempt to read draft story without auth token
  const draftReadRes = await fetch(`${FIRESTORE_REST}/stories/draft-companion`);
  assert.strictEqual(draftReadRes.status, 403, 'Public read of unpublished draft story must be forbidden (403)');
  console.log('  -> Verified: Published story is publicly readable; unpublished story returns 403 Forbidden.');
  passedCount++;

  // 7. Security Boundary: Content mutation authorization
  console.log('\n[TEST 7] Security: Non-admin mutation blocked vs Admin mutation allowed...');
  const testUser = await createAuthUser(`regular.${Date.now()}@siyar-test.org`, 'Pass12345!');
  const adminUser = await createAuthUser(`admin.${Date.now()}@siyar-test.org`, 'AdminPass12345!', true);

  // Non-admin attempt to delete a story
  const nonAdminDeleteRes = await fetch(`${FIRESTORE_REST}/stories/abu-bakr`, {
    method: 'DELETE',
    headers: { 'Authorization': `Bearer ${testUser.token}` },
  });
  assert.strictEqual(nonAdminDeleteRes.status, 403, 'Non-admin content delete must be rejected (403)');

  // Non-admin attempt to create a story
  const nonAdminCreateRes = await fetch(`${FIRESTORE_REST}/stories?documentId=hacked-story`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${testUser.token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields: { name: { stringValue: 'مخترق' } } }),
  });
  assert.strictEqual(nonAdminCreateRes.status, 403, 'Non-admin content create must be rejected (403)');

  // Admin attempt to create a verified story
  const adminCreateRes = await fetch(`${FIRESTORE_REST}/stories?documentId=admin-verified-story`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${adminUser.token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      fields: {
        id: { stringValue: 'admin-verified-story' },
        name: { stringValue: 'صحابي مصرح' },
        isPublished: { booleanValue: true },
        sortOrder: { integerValue: '99' },
      },
    }),
  });
  assert.strictEqual(adminCreateRes.status, 200, 'Admin with custom claim must be permitted to create content');
  console.log('  -> Verified: Non-admin writes rejected (403). Admin with custom claim accepted (200).');
  passedCount++;

  // 8. Security Boundary: User-owned progress isolation
  console.log('\n[TEST 8] Security: User data ownership isolation (Progress & Bookmarks)...');
  const userA = await createAuthUser(`usera.${Date.now()}@siyar-test.org`, 'PassUserA123!');
  const userB = await createAuthUser(`userb.${Date.now()}@siyar-test.org`, 'PassUserB123!');

  // User A writes their own progress
  const writeProgressRes = await fetch(
    `${FIRESTORE_REST}/users/${userA.uid}/progress?documentId=abu-bakr`,
    {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${userA.token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          storyId: { stringValue: 'abu-bakr' },
          isCompleted: { booleanValue: true },
          scrollPercent: { doubleValue: 1.0 },
        },
      }),
    }
  );
  assert.strictEqual(writeProgressRes.status, 200, 'User A writing own progress must succeed');

  // User B attempts to read User A's progress
  const readOtherProgressRes = await fetch(
    `${FIRESTORE_REST}/users/${userA.uid}/progress/abu-bakr`,
    {
      headers: { 'Authorization': `Bearer ${userB.token}` },
    }
  );
  assert.strictEqual(readOtherProgressRes.status, 403, 'User B reading User A progress must return 403 Forbidden');

  // User B attempts to overwrite User A's bookmarks
  const hackBookmarkRes = await fetch(
    `${FIRESTORE_REST}/users/${userA.uid}/bookmarks?documentId=abu-bakr`,
    {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${userB.token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: { storyId: { stringValue: 'abu-bakr' } },
      }),
    }
  );
  assert.strictEqual(hackBookmarkRes.status, 403, 'User B writing to User A bookmarks must return 403 Forbidden');

  // User A reads their own bookmarks successfully
  const readOwnBookmarkRes = await fetch(
    `${FIRESTORE_REST}/users/${userA.uid}/progress/abu-bakr`,
    {
      headers: { 'Authorization': `Bearer ${userA.token}` },
    }
  );
  assert.strictEqual(readOwnBookmarkRes.status, 200, 'User A reading own progress must succeed (200)');

  console.log('  -> Verified: User data strictly isolated by security rules; cross-user access rejected.');
  passedCount++;

  console.log(`\n======================================================`);
  console.log(`ALL ${passedCount}/8 FIRESTORE DATA LAYER & SECURITY TESTS PASSED!`);
  console.log(`======================================================\n`);
}

runTests().catch((err) => {
  console.error('\n❌ INTEGRATION TEST FAILURE:', err);
  process.exit(1);
});
