// scripts/migration/verify_production_import.mjs
// Comprehensive post-import verification against the live production Firestore database.

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PROJECT_ROOT = path.resolve(__dirname, '..', '..');
const PROJECT_ID = 'siyar-sahaba';

// Load token
const home = process.env.USERPROFILE || process.env.HOME || '';
const tokenPath = path.join(home, '.config', 'configstore', 'firebase-tools.json');
const tokenConfig = JSON.parse(fs.readFileSync(tokenPath, 'utf8'));
const token = tokenConfig.tokens.access_token;

console.log('======================================================');
console.log('STARTING POST-IMPORT PRODUCTION FIRESTORE VERIFICATION');
console.log(`Target: https://firestore.googleapis.com (Project: ${PROJECT_ID})`);
console.log('======================================================\n');

async function fetchCollection(colName) {
  const url = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents/${colName}?pageSize=300`;
  const res = await fetch(url, { headers: { 'Authorization': `Bearer ${token}` } });
  if (!res.ok) throw new Error(`Fetch ${colName} failed: ${res.status}`);
  const data = await res.json();
  return data.documents || [];
}

async function fetchDoc(colName, docId) {
  const url = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents/${colName}/${docId}`;
  const res = await fetch(url, { headers: { 'Authorization': `Bearer ${token}` } });
  if (!res.ok) throw new Error(`Fetch doc ${colName}/${docId} failed: ${res.status}`);
  return await res.json();
}

function unwrapField(field) {
  if (!field) return null;
  if ('stringValue' in field) return field.stringValue;
  if ('integerValue' in field) return parseInt(field.integerValue, 10);
  if ('booleanValue' in field) return field.booleanValue;
  if ('arrayValue' in field) return (field.arrayValue.values || []).map(unwrapField);
  if ('mapValue' in field) {
    const res = {};
    for (const [k, v] of Object.entries(field.mapValue.fields || {})) {
      res[k] = unwrapField(v);
    }
    return res;
  }
  if ('timestampValue' in field) return field.timestampValue;
  return null;
}

function unwrapDoc(doc) {
  const res = {};
  for (const [k, v] of Object.entries(doc.fields || {})) {
    res[k] = unwrapField(v);
  }
  return res;
}

async function runVerification() {
  let passed = 0;

  // 1. Inventory Counts
  console.log('[VERIFY 1/6] Validating document counts in production...');
  const [
    storiesDocs,
    categoriesDocs,
    timelineDocs,
    referencesDocs,
    wisdomDocs,
    quotesDocs,
  ] = await Promise.all([
    fetchCollection('stories'),
    fetchCollection('categories'),
    fetchCollection('timeline'),
    fetchCollection('references'),
    fetchCollection('wisdom'),
    fetchCollection('quotes'),
  ]);

  console.log(`  Stories:          ${storiesDocs.length} / 127`);
  console.log(`  Categories:       ${categoriesDocs.length} / 6`);
  console.log(`  Timeline Events:  ${timelineDocs.length} / 14`);
  console.log(`  Reference Works:  ${referencesDocs.length} / 10`);
  console.log(`  Wisdom Articles:  ${wisdomDocs.length} / 3`);
  console.log(`  Quotes:           ${quotesDocs.length} / 3`);

  if (storiesDocs.length !== 127) throw new Error('Stories count mismatch');
  if (categoriesDocs.length !== 6) throw new Error('Categories count mismatch');
  if (timelineDocs.length !== 14) throw new Error('Timeline count mismatch');
  if (referencesDocs.length !== 10) throw new Error('References count mismatch');
  if (wisdomDocs.length !== 3) throw new Error('Wisdom count mismatch');
  if (quotesDocs.length !== 3) throw new Error('Quotes count mismatch');
  console.log('  [PASS] All 6 collections have exact expected document counts.');
  passed++;

  // 2. Citations & Sections Aggregation
  console.log('\n[VERIFY 2/6] Validating aggregate citations and sections in production...');
  let totalCitations = 0;
  let totalSections = 0;
  let totalTags = 0;

  for (const doc of storiesDocs) {
    const data = unwrapDoc(doc);
    totalCitations += (data.citations || []).length;
    totalSections += (data.sections || []).length;
    totalTags += (data.categoryIds || []).length;
  }

  console.log(`  Total Embedded Citations: ${totalCitations} / 344`);
  console.log(`  Total Embedded Sections:  ${totalSections} / 425`);
  console.log(`  Total Category Tags:      ${totalTags} / 217`);

  if (totalCitations !== 344) throw new Error(`Citations count mismatch: expected 344, got ${totalCitations}`);
  if (totalSections !== 425) throw new Error(`Sections count mismatch: expected 425, got ${totalSections}`);
  if (totalTags !== 217) throw new Error(`Tags count mismatch: expected 217, got ${totalTags}`);
  console.log('  [PASS] Citations, sections, and multi-category tags verified in production.');
  passed++;

  // 3. Canonical & Legacy ID Resolution
  console.log('\n[VERIFY 3/6] Validating canonical and legacy story IDs in production...');
  const buraDoc = await fetchDoc('stories', 'bura-a');
  const buraData = unwrapDoc(buraDoc);
  if (buraData.id !== 'bura-a') throw new Error(`bura-a id mismatch: ${buraData.id}`);
  if (buraData.legacyId !== "bura'a") throw new Error(`bura-a legacyId mismatch: ${buraData.legacyId}`);
  if (!buraData.name.includes('البراء بن مالك')) throw new Error('bura-a name mismatch');
  console.log('  [PASS] Canonical document stories/bura-a verified with legacyId="bura\'a".');
  passed++;

  // 4. Edge Cases Historical Fidelity
  console.log('\n[VERIFY 4/6] Validating historical content fidelity and edge cases...');
  const [abuBakrDoc, abuObaydaDoc, ayyashDoc, ummHaniDoc, khwlaDoc, naimDoc] = await Promise.all([
    fetchDoc('stories', 'abu-bakr'),
    fetchDoc('stories', 'abu-obayda'),
    fetchDoc('stories', 'ayyash'),
    fetchDoc('stories', 'umm-hani'),
    fetchDoc('stories', 'khwla'),
    fetchDoc('stories', 'naim-masud'),
  ]);

  const abuBakr = unwrapDoc(abuBakrDoc);
  const abuObayda = unwrapDoc(abuObaydaDoc);
  const ayyash = unwrapDoc(ayyashDoc);
  const ummHani = unwrapDoc(ummHaniDoc);
  const khwla = unwrapDoc(khwlaDoc);
  const naim = unwrapDoc(naimDoc);

  if (abuBakr.laqab !== 'أمينُ هذه الأمة' || abuObayda.laqab !== 'أمينُ هذه الأمة') {
    throw new Error('Duplicate laqab edge case failed');
  }
  if (!ayyash.name.includes('عيااش')) throw new Error('Ayyash spelling edge case failed');
  if (ummHani.laqab !== 'عمةُ رسول الله ﷺ') throw new Error('Umm Hani laqab edge case failed');
  if (khwla.id !== 'khwla') throw new Error('Khwla ID edge case failed');
  if (!naim.categoryIds.includes('ansar')) throw new Error('Naim Masud category edge case failed');
  console.log('  [PASS] All historical/typographical edge cases verified intact in production.');
  passed++;

  // 5. User Data Isolation Check
  console.log('\n[VERIFY 5/6] Validating user-owned subcollections isolation...');
  const usersDocs = await fetchCollection('users');
  if (usersDocs.length > 0) throw new Error('Users collection was touched by migration!');
  console.log('  [PASS] Zero user documents touched in production.');
  passed++;

  // 6. Security & Public Read Check
  console.log('\n[VERIFY 6/6] Validating public read access against production Firestore...');
  const publicUrl = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents/stories/abu-bakr`;
  const pubRes = await fetch(publicUrl);
  if (!pubRes.ok) throw new Error(`Public read returned ${pubRes.status}`);
  const pubData = unwrapDoc(await pubRes.json());
  if (pubData.id !== 'abu-bakr') throw new Error('Public read returned wrong document');
  console.log('  [PASS] Public read of published story verified (status 200).');
  passed++;

  console.log('\n======================================================');
  console.log(`ALL ${passed}/6 PRODUCTION POST-IMPORT CHECKS PASSED!`);
  console.log('PRODUCTION FIRESTORE DATABASE IS 100% VERIFIED');
  console.log('======================================================\n');
}

runVerification().catch((err) => {
  console.error('\n[VERIFICATION FAILED]', err);
  process.exit(1);
});
