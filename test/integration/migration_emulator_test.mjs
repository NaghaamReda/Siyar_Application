// test/integration/migration_emulator_test.mjs
// Comprehensive integration test suite for Phase 05 Data Migration against Firebase Emulator.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';
import { runFirestoreMigration } from '../../scripts/migration/migrate_to_firestore.mjs';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PROJECT_ROOT = path.resolve(__dirname, '..', '..');
const FIXTURES_DIR = path.join(PROJECT_ROOT, 'migration', 'fixtures');

const PROJECT_ID = 'siyar-sahaba';
const FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
const AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';

process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_EMULATOR_HOST;
process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_EMULATOR_HOST;

console.log('\n======================================================');
console.log('STARTING PHASE 05 EMULATOR MIGRATION & INTEGRATION TESTS');
console.log(`Firestore Emulator: http://${FIRESTORE_EMULATOR_HOST}`);
console.log(`Project ID: ${PROJECT_ID}`);
console.log('======================================================\n');

if (admin.apps.length === 0) {
  admin.initializeApp({ projectId: PROJECT_ID });
}
const db = admin.firestore();

async function clearCollections(collectionNames) {
  for (const colName of collectionNames) {
    const snap = await db.collection(colName).get();
    if (snap.size > 0) {
      const batch = db.batch();
      snap.docs.forEach((d) => batch.delete(d.ref));
      await batch.commit();
    }
  }
}

async function runTests() {
  let passedCount = 0;

  // STEP 0: Clear content collections
  console.log('[SETUP] Clearing content collections in emulator...');
  await clearCollections(['stories', 'categories', 'timeline', 'references', 'wisdom', 'quotes', 'users']);
  console.log('  Content collections cleared.\n');

  // TEST 1: Execute Migration Run 1
  console.log('[TEST 1] Executing Migration Run 1 against Emulator...');
  const res1 = await runFirestoreMigration();
  assert.equal(res1.counts.stories, 127, 'Must migrate exactly 127 stories');
  assert.equal(res1.counts.categories, 6, 'Must migrate exactly 6 categories');
  assert.equal(res1.counts.timeline, 14, 'Must migrate exactly 14 timeline events');
  assert.equal(res1.counts.references, 10, 'Must migrate exactly 10 reference works');
  assert.equal(res1.counts.wisdom, 3, 'Must migrate exactly 3 wisdom articles');
  assert.equal(res1.counts.quotes, 3, 'Must migrate exactly 3 quotes');
  console.log('  [PASS] Test 1: All collection document counts verified.');
  passedCount++;

  // TEST 2: Citations Count and Preservation
  console.log('\n[TEST 2] Verifying embedded citations across all stories...');
  const allStoriesSnap = await db.collection('stories').get();
  let totalCitations = 0;
  for (const doc of allStoriesSnap.docs) {
    const data = doc.data();
    assert.ok(Array.isArray(data.citations), `Story ${doc.id} must have citations array`);
    totalCitations += data.citations.length;
  }
  assert.equal(totalCitations, 344, 'Total embedded citations must be exactly 344');
  console.log(`  [PASS] Test 2: Exactly 344 citations verified across all ${allStoriesSnap.size} story documents.`);
  passedCount++;

  // TEST 3: Query Correctness (Published & Ordering)
  console.log('\n[TEST 3] Verifying published stories query with sortOrder...');
  const publishedSnap = await db.collection('stories')
    .where('isPublished', '==', true)
    .orderBy('sortOrder', 'asc')
    .get();
  assert.equal(publishedSnap.size, 127, 'All 127 stories must be returned');
  const firstDoc = publishedSnap.docs[0].data();
  const lastDoc = publishedSnap.docs[126].data();
  assert.equal(firstDoc.id, 'abu-bakr', 'First story must be abu-bakr (sortOrder 1)');
  assert.equal(firstDoc.sortOrder, 1);
  assert.equal(lastDoc.id, 'umm-khalid', 'Last story must be umm-khalid (sortOrder 127)');
  assert.equal(lastDoc.sortOrder, 127);
  console.log('  [PASS] Test 3: Published stories query with sortOrder verified.');
  passedCount++;

  // TEST 4: Category Filtering Query
  console.log('\n[TEST 4] Verifying category filtering queries...');
  const kholafaSnap = await db.collection('stories')
    .where('categoryIds', 'array-contains', 'kholafa')
    .get();
  assert.equal(kholafaSnap.size, 4, 'kholafa category must return exactly 4 caliphs');
  const kholafaIds = kholafaSnap.docs.map(d => d.id).sort();
  assert.deepEqual(kholafaIds, ['abu-bakr', 'ali', 'omar', 'othman']);

  const nisaaSnap = await db.collection('stories')
    .where('categoryIds', 'array-contains', 'nisaa')
    .get();
  assert.equal(nisaaSnap.size, 27, 'nisaa category must return exactly 27 female companions');
  console.log('  [PASS] Test 4: Category queries returned exact expected membership.');
  passedCount++;

  // TEST 5: Canonical & Legacy ID Resolution
  console.log('\n[TEST 5] Verifying canonical and legacy lookup for Al-Bara ibn Malik...');
  const buraCanonicalDoc = await db.collection('stories').doc('bura-a').get();
  assert.ok(buraCanonicalDoc.exists, "Document 'stories/bura-a' must exist");
  assert.equal(buraCanonicalDoc.data().id, 'bura-a');
  assert.equal(buraCanonicalDoc.data().legacyId, "bura'a");

  // Fallback query via legacyId
  const buraLegacySnap = await db.collection('stories')
    .where('legacyId', '==', "bura'a")
    .limit(1)
    .get();
  assert.equal(buraLegacySnap.size, 1);
  assert.equal(buraLegacySnap.docs[0].id, 'bura-a');
  console.log('  [PASS] Test 5: Both canonical bura-a and legacyId bura\'a resolved.');
  passedCount++;

  // TEST 6: Known Edge Cases Content Verification
  console.log('\n[TEST 6] Verifying known historical/typographical edge cases...');
  const [abuBakrDoc, abuObaydaDoc, ayyashDoc, ummHaniDoc, khwlaDoc, naimDoc] = await Promise.all([
    db.collection('stories').doc('abu-bakr').get(),
    db.collection('stories').doc('abu-obayda').get(),
    db.collection('stories').doc('ayyash').get(),
    db.collection('stories').doc('umm-hani').get(),
    db.collection('stories').doc('khwla').get(),
    db.collection('stories').doc('naim-masud').get(),
  ]);

  // 1. Duplicate laqab
  assert.equal(abuBakrDoc.data().laqab, 'أمينُ هذه الأمة');
  assert.equal(abuObaydaDoc.data().laqab, 'أمينُ هذه الأمة');

  // 2. Ayyash spelling
  assert.ok(ayyashDoc.data().name.includes('عيااش'), "Ayyash name must preserve 'عيااش'");

  // 3. Umm Hani laqab
  assert.equal(ummHaniDoc.data().laqab, 'عمةُ رسول الله ﷺ');

  // 4. Khwla ID
  assert.ok(khwlaDoc.exists, "khwla document must exist");

  // 5. Naim Masud category
  assert.ok(naimDoc.data().categoryIds.includes('ansar'));

  console.log('  [PASS] Test 6: All historical edge cases verified intact.');
  passedCount++;

  // TEST 7: User-Owned Data Isolation
  console.log('\n[TEST 7] Verifying user subcollections remain untouched...');
  const usersSnap = await db.collection('users').get();
  assert.equal(usersSnap.size, 0, 'Migration must NOT touch or create users documents');
  console.log('  [PASS] Test 7: Zero user documents touched.');
  passedCount++;

  // TEST 8: Idempotency Verification (Run 2)
  console.log('\n[TEST 8] Executing Migration Run 2 to test idempotency...');
  const res2 = await runFirestoreMigration();
  assert.equal(res2.counts.stories, 127);
  assert.equal(res2.counts.categories, 6);
  assert.equal(res2.counts.timeline, 14);
  assert.equal(res2.counts.references, 10);
  assert.equal(res2.counts.wisdom, 3);
  assert.equal(res2.counts.quotes, 3);

  // Check total counts after second run
  const storiesAfterSnap = await db.collection('stories').get();
  assert.equal(storiesAfterSnap.size, 127, 'Stories collection must remain exactly 127 (zero duplicates)');
  console.log('  [PASS] Test 8: Migration is strictly idempotent (zero duplicates created).');
  passedCount++;

  // TEST 9: Security Rules Read/Write Boundary Check
  console.log('\n[TEST 9] Verifying Firestore Security Rules against migrated content...');
  const FIRESTORE_REST = `http://${FIRESTORE_EMULATOR_HOST}/v1/projects/${PROJECT_ID}/databases/(default)/documents`;
  
  // Public world read of published story
  const pubReadRes = await fetch(`${FIRESTORE_REST}/stories/abu-bakr`);
  assert.equal(pubReadRes.status, 200, 'Public world read for published story must return 200');

  // Unauthenticated write attempt to content collection
  const unauthWriteRes = await fetch(`${FIRESTORE_REST}/stories/malicious-doc`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ fields: { name: { stringValue: 'hacked' } } }),
  });
  assert.equal(unauthWriteRes.status, 403, 'Unauthenticated content mutation must return 403 Forbidden');
  console.log('  [PASS] Test 9: Firestore security rules intact and protecting migrated data.');
  passedCount++;

  console.log('\n======================================================');
  console.log(`ALL ${passedCount}/9 EMULATOR MIGRATION TESTS PASSED!`);
  console.log('======================================================\n');
}

runTests().catch((err) => {
  console.error('\n[TEST FAILED]', err);
  process.exit(1);
});
