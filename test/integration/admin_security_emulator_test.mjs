// test/integration/admin_security_emulator_test.mjs
// Authoritative security boundary verification suite testing Firestore Security Rules
// and Cloud Functions callable authorization boundaries against the Firebase Emulator Suite.

import assert from 'node:assert/strict';
import admin from '../../functions/node_modules/firebase-admin/lib/index.js';

const PROJECT_ID = 'siyar-sahaba';
const AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
const FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
const FUNCTIONS_EMULATOR_HOST = process.env.FUNCTIONS_EMULATOR_HOST || '127.0.0.1:5001';

process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_EMULATOR_HOST;
process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_EMULATOR_HOST;

console.log(`\n======================================================`);
console.log(`Starting Phase 06 Admin Security & Authorization Integration Tests`);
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
    // Sign in to get refreshed token containing the custom claim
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

async function runAdminSecurityTests() {
  let passedCount = 0;

  console.log('[SETUP] Provisioning test actors on Auth Emulator...');
  const nonAdmin = await createAuthUser(`regular_${Date.now()}@siyar.local`, 'Password123!', false);
  const adminActor = await createAuthUser(`admin_${Date.now()}@siyar.local`, 'Password123!', true);
  const secondAdmin = await createAuthUser(`admin2_${Date.now()}@siyar.local`, 'Password123!', true);
  console.log(`  ✓ Regular User UID: ${nonAdmin.uid}`);
  console.log(`  ✓ Admin Actor UID: ${adminActor.uid}`);
  console.log(`  ✓ Second Admin UID: ${secondAdmin.uid}`);

  // TEST 1: Non-admin write to stories collection must be REJECTED
  console.log('\n[TEST 1] Non-admin attempting write to /stories -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/stories/unauthorized-story`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${nonAdmin.token}`,
      },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'سيرة غير مصرح بها' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin write to /stories was blocked by Firestore Security Rules.');
    passedCount++;
  }

  // TEST 2: Admin write to stories collection must SUCCEED
  console.log('\n[TEST 2] Verified admin writing to /stories -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/stories/test-admin-story`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          id: { stringValue: 'test-admin-story' },
          name: { stringValue: 'سيرة اختبار الإدارة' },
          sortOrder: { integerValue: '999' },
          isPublished: { booleanValue: true },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Admin write to /stories was permitted.');
    passedCount++;
  }

  // TEST 3: Non-admin write to /categories must be REJECTED
  console.log('\n[TEST 3] Non-admin write to /categories -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/categories/unauthorized-cat`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${nonAdmin.token}`,
      },
      body: JSON.stringify({
        fields: {
          nameAr: { stringValue: 'تصنيف غير مصرح' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin write to /categories was blocked.');
    passedCount++;
  }

  // TEST 4: Admin write to /categories must SUCCEED
  console.log('\n[TEST 4] Admin write to /categories -> MUST SUCCEED (200)');
  {
    const res = await fetch(`${FIRESTORE_REST}/categories/test-admin-cat`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          nameAr: { stringValue: 'تصنيف إداري تجريبي' },
          sortOrder: { integerValue: '99' },
        },
      }),
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Admin write to /categories was permitted.');
    passedCount++;
  }

  // TEST 5: Non-admin create in /audit_logs must be REJECTED
  console.log('\n[TEST 5] Non-admin attempting to create audit log -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/audit_logs/fake-log-1`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${nonAdmin.token}`,
      },
      body: JSON.stringify({
        fields: {
          actorUid: { stringValue: nonAdmin.uid },
          action: { stringValue: 'UNAUTHORIZED_LOG' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden, got ${res.status}`);
    console.log('  ✓ Verified: Non-admin creation of audit log was blocked.');
    passedCount++;
  }

  // Helper: Commit an audit log entry via Firestore REST API :commit endpoint
  async function writeAuditLog({
    token,
    logId,
    actorUid,
    actorEmail,
    action,
    targetCollection,
    entityId,
    useServerTimestamp = true,
    clientTimestamp = null,
    omitFields = [],
  }) {
    const fields = {};
    if (!omitFields.includes('actorUid') && actorUid !== undefined) {
      fields.actorUid = { stringValue: actorUid };
    }
    if (!omitFields.includes('actorEmail') && actorEmail !== undefined) {
      fields.actorEmail = { stringValue: actorEmail };
    }
    if (!omitFields.includes('action') && action !== undefined) {
      fields.action = { stringValue: action };
    }
    if (!omitFields.includes('targetCollection') && targetCollection !== undefined) {
      fields.targetCollection = { stringValue: targetCollection };
    }
    if (!omitFields.includes('entityId') && entityId !== undefined) {
      fields.entityId = { stringValue: entityId };
    }
    if (!omitFields.includes('timestamp')) {
      if (!useServerTimestamp && clientTimestamp) {
        fields.timestamp = { timestampValue: clientTimestamp };
      }
    }

    const write = {
      update: {
        name: `projects/${PROJECT_ID}/databases/(default)/documents/audit_logs/${logId}`,
        fields,
      },
    };

    if (useServerTimestamp) {
      write.updateTransforms = [
        {
          fieldPath: 'timestamp',
          setToServerValue: 'REQUEST_TIME',
        },
      ];
    }

    const res = await fetch(`${FIRESTORE_REST}:commit`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ writes: [write] }),
    });

    return res;
  }

  // TEST 6: Admin creating valid audit log with server timestamp and complete schema must SUCCEED
  const auditLogId = `audit_${Date.now()}`;
  console.log('\n[TEST 6] Admin creating valid audit log with server timestamp & schema -> MUST SUCCEED (200)');
  {
    const res = await writeAuditLog({
      token: adminActor.token,
      logId: auditLogId,
      actorUid: adminActor.uid,
      actorEmail: adminActor.email,
      action: 'UPDATE',
      targetCollection: 'stories',
      entityId: 'test-admin-story',
      useServerTimestamp: true,
    });
    assert.equal(res.status, 200, `Expected 200 OK, got ${res.status}`);
    console.log('  ✓ Verified: Legitimate admin audit log creation was accepted.');
    passedCount++;
  }

  // TEST 7: Anti-Spoofing Proof: Admin attempting to spoof another admin's actorUid -> MUST BE REJECTED
  console.log('\n[TEST 7] Anti-Spoofing: Admin attempting to set actorUid = secondAdmin.uid -> MUST BE REJECTED (403)');
  {
    const spoofLogId = `audit_spoof_${Date.now()}`;
    const res = await writeAuditLog({
      token: adminActor.token,
      logId: spoofLogId,
      actorUid: secondAdmin.uid, // Attempting to blame secondAdmin while authenticating as adminActor!
      actorEmail: secondAdmin.email,
      action: 'DELETE',
      targetCollection: 'stories',
      entityId: 'abu-bakr',
      useServerTimestamp: true,
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden on spoofing attempt, got ${res.status}`);
    console.log('  ✓ Verified: Rule enforced request.resource.data.actorUid == request.auth.uid; spoofing was blocked.');
    passedCount++;
  }

  // TEST 8: Append-Only Proof: Attempting to UPDATE an existing audit log -> MUST BE REJECTED
  console.log('\n[TEST 8] Append-Only Proof: Admin attempting to update existing audit log -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/audit_logs/${auditLogId}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          action: { stringValue: 'ALTERED_ACTION' },
        },
      }),
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden on audit log update, got ${res.status}`);
    console.log('  ✓ Verified: Audit log update was blocked (allow update: if false).');
    passedCount++;
  }

  // TEST 9: Append-Only Proof: Attempting to DELETE an existing audit log -> MUST BE REJECTED
  console.log('\n[TEST 9] Append-Only Proof: Admin attempting to delete existing audit log -> MUST BE REJECTED (403)');
  {
    const res = await fetch(`${FIRESTORE_REST}/audit_logs/${auditLogId}`, {
      method: 'DELETE',
      headers: {
        Authorization: `Bearer ${adminActor.token}`,
      },
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden on audit log delete, got ${res.status}`);
    console.log('  ✓ Verified: Audit log deletion was blocked (allow delete: if false).');
    passedCount++;
  }

  // TEST 11: Action Validation: Admin attempting audit log with invalid action -> MUST BE REJECTED
  console.log('\n[TEST 11] Action Validation: Admin submitting invalid action -> MUST BE REJECTED (403)');
  {
    const invalidActionLogId = `audit_invalid_action_${Date.now()}`;
    const res = await writeAuditLog({
      token: adminActor.token,
      logId: invalidActionLogId,
      actorUid: adminActor.uid,
      actorEmail: adminActor.email,
      action: 'FABRICATED_ACTION', // Not in approved actions set
      targetCollection: 'stories',
      entityId: 'test-admin-story',
      useServerTimestamp: true,
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden on invalid action, got ${res.status}`);
    console.log('  ✓ Verified: Rule rejected invalid action.');
    passedCount++;
  }

  // TEST 12: Target Validation: Admin attempting audit log with invalid targetCollection -> MUST BE REJECTED
  console.log('\n[TEST 12] Target Validation: Admin submitting invalid targetCollection -> MUST BE REJECTED (403)');
  {
    const invalidTargetLogId = `audit_invalid_target_${Date.now()}`;
    const res = await writeAuditLog({
      token: adminActor.token,
      logId: invalidTargetLogId,
      actorUid: adminActor.uid,
      actorEmail: adminActor.email,
      action: 'UPDATE',
      targetCollection: 'unauthorized_collection', // Not an admin-managed collection
      entityId: 'test-admin-story',
      useServerTimestamp: true,
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden on invalid targetCollection, got ${res.status}`);
    console.log('  ✓ Verified: Rule rejected unauthorized targetCollection.');
    passedCount++;
  }

  // TEST 13: Schema Validation: Admin attempting audit log with missing required fields -> MUST BE REJECTED
  console.log('\n[TEST 13] Schema Validation: Admin submitting audit log missing entityId -> MUST BE REJECTED (403)');
  {
    const missingFieldLogId = `audit_missing_field_${Date.now()}`;
    const res = await writeAuditLog({
      token: adminActor.token,
      logId: missingFieldLogId,
      actorUid: adminActor.uid,
      actorEmail: adminActor.email,
      action: 'UPDATE',
      targetCollection: 'stories',
      useServerTimestamp: true,
      omitFields: ['entityId'], // Missing required entityId
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden on missing schema fields, got ${res.status}`);
    console.log('  ✓ Verified: Rule enforced required schema fields.');
    passedCount++;
  }

  // TEST 14: Timestamp Integrity: Admin attempting client-specified timestamp -> MUST BE REJECTED
  console.log('\n[TEST 14] Timestamp Integrity: Admin submitting arbitrary client timestamp -> MUST BE REJECTED (403)');
  {
    const clientTsLogId = `audit_client_ts_${Date.now()}`;
    const res = await writeAuditLog({
      token: adminActor.token,
      logId: clientTsLogId,
      actorUid: adminActor.uid,
      actorEmail: adminActor.email,
      action: 'UPDATE',
      targetCollection: 'stories',
      entityId: 'test-admin-story',
      useServerTimestamp: false,
      clientTimestamp: '2020-01-01T00:00:00Z', // Fabricated client timestamp
    });
    assert.equal(res.status, 403, `Expected 403 Forbidden on client-controlled timestamp, got ${res.status}`);
    console.log('  ✓ Verified: Rule enforced request.resource.data.timestamp == request.time.');
    passedCount++;
  }

  // TEST 18: SEC-ADM-01 - Admin provisioning question and answer key
  const testQuizId = `quiz_sec_${Date.now()}`;
  const testQuestionId = `q_sec_1`;
  console.log('\n[TEST 18] SEC-ADM-01: Admin creates public question and protected answer key');
  {
    // A: Admin writes public question (no answer key)
    const qRes = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/${testQuizId}/questions/${testQuestionId}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          id: { stringValue: testQuestionId },
          quizId: { stringValue: testQuizId },
          questionText: { stringValue: 'سؤال أمني تجريبي' },
          choices: { arrayValue: { values: [{ stringValue: 'أ' }, { stringValue: 'ب' }] } },
          sortOrder: { integerValue: '1' },
        },
      }),
    });
    assert.equal(qRes.status, 200, `Expected 200 OK for admin question write, got ${qRes.status}`);

    // B: Admin writes protected answer key to answers subcollection
    const aRes = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/${testQuizId}/answers/${testQuestionId}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        fields: {
          questionId: { stringValue: testQuestionId },
          correctChoiceIndex: { integerValue: '0' },
        },
      }),
    });
    assert.equal(aRes.status, 200, `Expected 200 OK for admin answer write, got ${aRes.status}`);
    console.log('  ✓ Verified: Admin successfully created public question and protected answer key.');
    passedCount++;
  }

  // TEST 19: SEC-ADM-01 - Non-admin can read public question, but CANNOT read protected answer key
  console.log('\n[TEST 19] SEC-ADM-01: Non-admin reads question (200) vs answers (403)');
  {
    // A: Non-admin reads public question -> MUST SUCCEED (200)
    const qReadRes = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/${testQuizId}/questions/${testQuestionId}`, {
      headers: { Authorization: `Bearer ${nonAdmin.token}` },
    });
    assert.equal(qReadRes.status, 200, `Expected 200 OK for non-admin question read, got ${qReadRes.status}`);
    const qData = await qReadRes.json();
    assert.equal(qData.fields?.correctChoiceIndex, undefined, 'Public question document MUST NOT contain correctChoiceIndex');
    console.log('  ✓ Verified: Non-admin successfully read public question without answer key.');

    // B: Non-admin reads protected answer key -> MUST BE REJECTED (403)
    const aReadRes = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/${testQuizId}/answers/${testQuestionId}`, {
      headers: { Authorization: `Bearer ${nonAdmin.token}` },
    });
    assert.equal(aReadRes.status, 403, `Expected 403 Forbidden for non-admin answer read, got ${aReadRes.status}`);
    console.log('  ✓ Verified: Non-admin read of answers/{questionId} was blocked by security rules.');
    passedCount++;
  }

  // TEST 20: SEC-ADM-01 - Non-admin write attempts to questions and answers MUST BE REJECTED (403)
  console.log('\n[TEST 20] SEC-ADM-01: Non-admin write to questions or answers -> MUST BE REJECTED (403)');
  {
    // A: Non-admin writing to questions
    const qWriteRes = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/${testQuizId}/questions/tamper-q`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${nonAdmin.token}`,
      },
      body: JSON.stringify({
        fields: { questionText: { stringValue: 'محاولة تعديل غير مصرحة' } },
      }),
    });
    assert.equal(qWriteRes.status, 403, `Expected 403 Forbidden, got ${qWriteRes.status}`);

    // B: Non-admin writing to answers
    const aWriteRes = await fetch(`${FIRESTORE_REST}/children_learning_quizzes/${testQuizId}/answers/tamper-q`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${nonAdmin.token}`,
      },
      body: JSON.stringify({
        fields: { correctChoiceIndex: { integerValue: '1' } },
      }),
    });
    assert.equal(aWriteRes.status, 403, `Expected 403 Forbidden, got ${aWriteRes.status}`);
    console.log('  ✓ Verified: Non-admin writes to questions and answers subcollections are strictly rejected.');
    passedCount++;
  }

  // TEST 10: Callable Cloud Function lookupUserAccount authorization
  console.log('\n[TEST 10] Cloud Function lookupUserAccount: Non-admin vs Admin authorization');
  let functionsRunning = false;
  try {
    const probeRes = await fetch(`http://${FUNCTIONS_EMULATOR_HOST}/${PROJECT_ID}/me-central1/healthCheck`);
    functionsRunning = probeRes.status === 200;
  } catch (_) {
    functionsRunning = false;
  }

  if (!functionsRunning) {
    console.log('  [NOTE] Cloud Functions emulator not reachable on host; skipping callable function tests.');
  } else {
    // A: Non-admin calling lookupUserAccount
    const nonAdminRes = await fetch(`${FUNCTIONS_CALLABLE_URL}/lookupUserAccount`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${nonAdmin.token}`,
      },
      body: JSON.stringify({ data: { query: adminActor.email } }),
    });
    assert.equal(nonAdminRes.status, 403, `Expected 403 Forbidden for non-admin function call, got ${nonAdminRes.status}`);
    console.log('  ✓ Verified: Non-admin caller was rejected with permission-denied.');

    // B: Admin calling lookupUserAccount
    const adminRes = await fetch(`${FUNCTIONS_CALLABLE_URL}/lookupUserAccount`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({ data: { query: nonAdmin.email } }),
    });
    const adminText = await adminRes.text();
    let adminBody;
    try { adminBody = JSON.parse(adminText); } catch (_) {
      throw new Error(`Admin function response not JSON: ${adminText}`);
    }
    assert.equal(adminRes.status, 200, `Expected 200 OK for admin function call, got ${adminRes.status}`);
    assert.equal(adminBody.result?.success, true);
    assert.equal(adminBody.result?.user?.uid, nonAdmin.uid);
    assert.equal(adminBody.result?.user?.email, nonAdmin.email);
    assert.equal(adminBody.result?.user?.password, undefined, 'Password must never be returned');
    assert.equal(adminBody.result?.user?.idToken, undefined, 'Tokens must never be returned');
    console.log('  ✓ Verified: Admin caller successfully received sanitized user metadata.');
    passedCount++;

    // TEST 15: Input Clamp: lookupUserAccount with query > 128 characters -> MUST BE REJECTED (400)
    console.log('\n[TEST 15] Abuse Hardening: lookupUserAccount with query > 128 chars -> MUST BE REJECTED (400)');
    const oversizedQuery = 'a'.repeat(129);
    const clampRes = await fetch(`${FUNCTIONS_CALLABLE_URL}/lookupUserAccount`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({ data: { query: oversizedQuery } }),
    });
    assert.equal(clampRes.status, 400, `Expected 400 invalid-argument for oversized query, got ${clampRes.status}`);
    console.log('  ✓ Verified: Oversized lookup query was rejected before backend processing.');
    passedCount++;

    // TEST 16: Self-Revocation Protection: Admin attempting to revoke own admin role -> MUST BE REJECTED
    console.log('\n[TEST 16] Privilege Hardening: Admin attempting self-revocation -> MUST BE REJECTED (400 failed-precondition)');
    const selfRevokeRes = await fetch(`${FUNCTIONS_CALLABLE_URL}/setAdminRole`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        data: { targetUid: adminActor.uid, isAdmin: false },
      }),
    });
    assert.equal(selfRevokeRes.status, 400, `Expected 400 failed-precondition on self-revocation, got ${selfRevokeRes.status}`);
    console.log('  ✓ Verified: Admin self-revocation was blocked by server-side precondition.');
    passedCount++;

    // TEST 17: Audit Logging on Admin Role Mutation: Granting admin creates audit record
    console.log('\n[TEST 17] Audit Hardening: setAdminRole granting role creates server-side audit log');
    const testTargetUser = await createAuthUser(`target_${Date.now()}@siyar.local`, 'Password123!', false);
    const grantRes = await fetch(`${FUNCTIONS_CALLABLE_URL}/setAdminRole`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminActor.token}`,
      },
      body: JSON.stringify({
        data: { targetUid: testTargetUser.uid, isAdmin: true },
      }),
    });
    assert.equal(grantRes.status, 200, `Expected 200 OK for setAdminRole grant, got ${grantRes.status}`);
    const auditQuery = await db
      .collection('audit_logs')
      .where('action', '==', 'GRANT_ADMIN')
      .where('entityId', '==', testTargetUser.uid)
      .get();
    assert.equal(auditQuery.docs.length, 1, 'Exactly one GRANT_ADMIN audit log must exist');
    const logData = auditQuery.docs[0].data();
    assert.equal(logData.actorUid, adminActor.uid);
    assert.equal(logData.targetCollection, 'users');
    console.log('  ✓ Verified: setAdminRole successfully created authoritative server-side audit log.');
    passedCount++;
  }

  console.log('\n======================================================');
  console.log(`Phase 06/11 Admin Security Emulator Tests: ALL ${passedCount} PASSED`);
  console.log('======================================================\n');
}

runAdminSecurityTests()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('Test failure:', err);
    process.exit(1);
  });
