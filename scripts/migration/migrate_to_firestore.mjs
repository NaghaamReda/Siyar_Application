// scripts/migration/migrate_to_firestore.mjs
// Deterministic Firestore migration runner for Phase 05.
// Supports both Firebase Firestore Emulator and Production migration with safety guards.

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PROJECT_ROOT = path.resolve(__dirname, '..', '..');
const FIXTURES_DIR = path.join(PROJECT_ROOT, 'migration', 'fixtures');

const args = process.argv.slice(2);
const targetArg = args.find((a) => a.startsWith('--target='));
const confirmArg = args.find((a) => a.startsWith('--confirm='));

const target = targetArg ? targetArg.split('=')[1] : 'emulator';
const confirm = confirmArg ? confirmArg.split('=')[1] : '';

const PROJECT_ID = process.env.GCLOUD_PROJECT || 'siyar-sahaba';

function loadFixture(filename) {
  const filePath = path.join(FIXTURES_DIR, filename);
  if (!fs.existsSync(filePath)) {
    throw new Error(`Fixture file not found: ${filePath}`);
  }
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

function toFirestoreFields(obj) {
  const fields = {};
  for (const [k, v] of Object.entries(obj)) {
    if (v !== undefined) {
      fields[k] = toFirestoreValue(v);
    }
  }
  return fields;
}

function toFirestoreValue(val) {
  if (val === null || val === undefined) return { nullValue: null };
  if (typeof val === 'string') return { stringValue: val };
  if (typeof val === 'boolean') return { booleanValue: val };
  if (typeof val === 'number') {
    if (Number.isInteger(val)) return { integerValue: val.toString() };
    return { doubleValue: val };
  }
  if (Array.isArray(val)) {
    return { arrayValue: { values: val.map(toFirestoreValue) } };
  }
  if (typeof val === 'object') {
    return { mapValue: { fields: toFirestoreFields(val) } };
  }
  return { stringValue: String(val) };
}

// -------------------------------------------------------------
// Production Migration Runner (via Firestore REST API + OAuth)
// -------------------------------------------------------------
async function runProductionMigration() {
  if (confirm !== 'PRODUCTION_IMPORT_AUTHORIZED') {
    console.error('\n[SAFETY BLOCK] Production import requires explicit confirmation:');
    console.error('  --target=production --confirm=PRODUCTION_IMPORT_AUTHORIZED\n');
    process.exit(1);
  }

  console.log('\n======================================================');
  console.log('STARTING PRODUCTION FIRESTORE MIGRATION');
  console.log(`Target Project: ${PROJECT_ID}`);
  console.log('======================================================\n');

  const startTime = Date.now();

  // Load OAuth token from Firebase CLI config
  const home = process.env.USERPROFILE || process.env.HOME || '';
  const tokenPath = path.join(home, '.config', 'configstore', 'firebase-tools.json');
  if (!fs.existsSync(tokenPath)) {
    throw new Error(`Firebase CLI auth config not found at ${tokenPath}`);
  }
  const tokenConfig = JSON.parse(fs.readFileSync(tokenPath, 'utf8'));
  const token = tokenConfig.tokens?.access_token;
  if (!token) {
    throw new Error('No valid OAuth access token found in Firebase CLI config.');
  }

  // 1. Load fixtures
  console.log('[1/4] Loading intermediate JSON fixtures from:', FIXTURES_DIR);
  const stories = loadFixture('stories.json');
  const categories = loadFixture('categories.json');
  const timelineEvents = loadFixture('timeline_events.json');
  const referenceWorks = loadFixture('reference_works.json');
  const wisdomArticles = loadFixture('wisdom_articles.json');
  const quotes = loadFixture('quotes.json');

  console.log(`  Loaded:
    - ${stories.length} stories
    - ${categories.length} categories
    - ${timelineEvents.length} timeline milestones
    - ${referenceWorks.length} reference works
    - ${wisdomArticles.length} wisdom articles
    - ${quotes.length} quotes`);

  // 2. Prepare atomic commit payload
  console.log('\n[2/4] Preparing atomic commit writes for production...');
  const writes = [];
  const nowIso = new Date().toISOString();

  for (const cat of categories) {
    writes.push({
      update: {
        name: `projects/${PROJECT_ID}/databases/(default)/documents/categories/${cat.id}`,
        fields: toFirestoreFields({ ...cat, updatedAt: nowIso }),
      },
    });
  }

  for (const evt of timelineEvents) {
    writes.push({
      update: {
        name: `projects/${PROJECT_ID}/databases/(default)/documents/timeline/${evt.id}`,
        fields: toFirestoreFields({ ...evt, updatedAt: nowIso }),
      },
    });
  }

  for (const rw of referenceWorks) {
    writes.push({
      update: {
        name: `projects/${PROJECT_ID}/databases/(default)/documents/references/${rw.id}`,
        fields: toFirestoreFields({ ...rw, updatedAt: nowIso }),
      },
    });
  }

  for (const w of wisdomArticles) {
    writes.push({
      update: {
        name: `projects/${PROJECT_ID}/databases/(default)/documents/wisdom/${w.id}`,
        fields: toFirestoreFields({ ...w, updatedAt: nowIso }),
      },
    });
  }

  for (const q of quotes) {
    writes.push({
      update: {
        name: `projects/${PROJECT_ID}/databases/(default)/documents/quotes/${q.id}`,
        fields: toFirestoreFields({ ...q, updatedAt: nowIso }),
      },
    });
  }

  for (const story of stories) {
    writes.push({
      update: {
        name: `projects/${PROJECT_ID}/databases/(default)/documents/stories/${story.id}`,
        fields: toFirestoreFields({ ...story, updatedAt: nowIso }),
      },
    });
  }

  console.log(`  Total operations staged: ${writes.length}`);

  // 3. Commit to Production in batches (max 500 per batch)
  console.log('\n[3/4] Sending atomic commits to production Firestore...');
  const BATCH_SIZE = 250;
  const url = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents:commit`;

  for (let i = 0; i < writes.length; i += BATCH_SIZE) {
    const chunk = writes.slice(i, i + BATCH_SIZE);
    console.log(`  Committing batch ${Math.floor(i / BATCH_SIZE) + 1} (${chunk.length} documents)...`);
    const commitRes = await fetch(url, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ writes: chunk }),
    });

    if (!commitRes.ok) {
      const errText = await commitRes.text();
      throw new Error(`Production commit failed (${commitRes.status}): ${errText}`);
    }
    console.log(`  Batch ${Math.floor(i / BATCH_SIZE) + 1} committed successfully.`);
  }

  // 4. Post-Import Verification against Production
  console.log('\n[4/4] Performing post-import verification against production Firestore...');
  async function getCollectionCount(colName) {
    const fetchUrl = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents/${colName}?pageSize=300`;
    const res = await fetch(fetchUrl, {
      headers: { 'Authorization': `Bearer ${token}` },
    });
    if (!res.ok) throw new Error(`Failed to query ${colName}: ${res.status}`);
    const data = await res.json();
    return data.documents ? data.documents.length : 0;
  }

  const [
    storiesCount,
    categoriesCount,
    timelineCount,
    referencesCount,
    wisdomCount,
    quotesCount,
  ] = await Promise.all([
    getCollectionCount('stories'),
    getCollectionCount('categories'),
    getCollectionCount('timeline'),
    getCollectionCount('references'),
    getCollectionCount('wisdom'),
    getCollectionCount('quotes'),
  ]);

  const elapsedMs = Date.now() - startTime;

  const result = {
    target: 'production',
    projectId: PROJECT_ID,
    elapsedMs,
    counts: {
      stories: storiesCount,
      categories: categoriesCount,
      timeline: timelineCount,
      references: referencesCount,
      wisdom: wisdomCount,
      quotes: quotesCount,
    },
  };

  console.log('\n======================================================');
  console.log('PRODUCTION MIGRATION COMPLETED SUCCESSFULLY');
  console.log(`Duration:     ${elapsedMs} ms`);
  console.log(`Stories:      ${result.counts.stories} / ${stories.length}`);
  console.log(`Categories:   ${result.counts.categories} / ${categories.length}`);
  console.log(`Timeline:     ${result.counts.timeline} / ${timelineEvents.length}`);
  console.log(`References:   ${result.counts.references} / ${referenceWorks.length}`);
  console.log(`Wisdom:       ${result.counts.wisdom} / ${wisdomArticles.length}`);
  console.log(`Quotes:       ${result.counts.quotes} / ${quotes.length}`);
  console.log('======================================================\n');

  return result;
}

// -------------------------------------------------------------
// Emulator Migration Runner (via Admin SDK)
// -------------------------------------------------------------
async function runEmulatorMigration() {
  const EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
  process.env.FIRESTORE_EMULATOR_HOST = EMULATOR_HOST;

  if (admin.apps.length === 0) {
    admin.initializeApp({ projectId: PROJECT_ID });
  }
  const db = admin.firestore();

  const startTime = Date.now();

  const stories = loadFixture('stories.json');
  const categories = loadFixture('categories.json');
  const timelineEvents = loadFixture('timeline_events.json');
  const referenceWorks = loadFixture('reference_works.json');
  const wisdomArticles = loadFixture('wisdom_articles.json');
  const quotes = loadFixture('quotes.json');

  const batches = [];
  let currentBatch = db.batch();
  let opCount = 0;

  function queueSet(docRef, data) {
    currentBatch.set(docRef, data, { merge: true });
    opCount++;
    if (opCount >= 450) {
      batches.push(currentBatch);
      currentBatch = db.batch();
      opCount = 0;
    }
  }

  const nowTimestamp = admin.firestore.FieldValue.serverTimestamp();

  for (const cat of categories) {
    queueSet(db.collection('categories').doc(cat.id), { ...cat, updatedAt: nowTimestamp });
  }
  for (const evt of timelineEvents) {
    queueSet(db.collection('timeline').doc(evt.id), { ...evt, updatedAt: nowTimestamp });
  }
  for (const rw of referenceWorks) {
    queueSet(db.collection('references').doc(rw.id), { ...rw, updatedAt: nowTimestamp });
  }
  for (const w of wisdomArticles) {
    queueSet(db.collection('wisdom').doc(w.id), { ...w, updatedAt: nowTimestamp });
  }
  for (const q of quotes) {
    queueSet(db.collection('quotes').doc(q.id), { ...q, updatedAt: nowTimestamp });
  }
  for (const story of stories) {
    queueSet(db.collection('stories').doc(story.id), { ...story, updatedAt: nowTimestamp });
  }

  if (opCount > 0) {
    batches.push(currentBatch);
  }

  for (let i = 0; i < batches.length; i++) {
    await batches[i].commit();
  }

  const [
    storiesSnap,
    categoriesSnap,
    timelineSnap,
    referencesSnap,
    wisdomSnap,
    quotesSnap,
  ] = await Promise.all([
    db.collection('stories').get(),
    db.collection('categories').get(),
    db.collection('timeline').get(),
    db.collection('references').get(),
    db.collection('wisdom').get(),
    db.collection('quotes').get(),
  ]);

  return {
    target: 'emulator',
    projectId: PROJECT_ID,
    elapsedMs: Date.now() - startTime,
    counts: {
      stories: storiesSnap.size,
      categories: categoriesSnap.size,
      timeline: timelineSnap.size,
      references: referencesSnap.size,
      wisdom: wisdomSnap.size,
      quotes: quotesSnap.size,
    },
  };
}

export async function runFirestoreMigration() {
  if (target === 'production') {
    return runProductionMigration();
  } else {
    return runEmulatorMigration();
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  runFirestoreMigration().catch((err) => {
    console.error('\n[MIGRATION ERROR]', err);
    process.exit(1);
  });
}
