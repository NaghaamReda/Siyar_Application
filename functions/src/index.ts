import * as admin from 'firebase-admin';
import { FieldValue } from 'firebase-admin/firestore';
import * as identity from 'firebase-functions/v2/identity';
import { setGlobalOptions } from 'firebase-functions/v2';
import { onCall, HttpsError, onRequest } from 'firebase-functions/v2/https';

// Set global region to me-central1 (Doha, Qatar)
setGlobalOptions({ region: 'me-central1' });

/**
 * Resolves authoritative Storage bucket name.
 * - Prioritizes explicit STORAGE_BUCKET_NAME env var.
 * - Defaults to <projectId>.appspot.com under local emulator.
 * - Defaults to <projectId>.firebasestorage.app for production cloud deployment.
 */
export function getStorageBucketName(): string {
  if (process.env.STORAGE_BUCKET_NAME) {
    return process.env.STORAGE_BUCKET_NAME;
  }
  const projectId = process.env.GCLOUD_PROJECT || 'siyar-sahaba';
  if (process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
    return `${projectId}.appspot.com`;
  }
  return `${projectId}.firebasestorage.app`;
}

// Global App Check enforcement flag (configurable via environment variable; disabled by default for emulator compatibility)
const enforceAppCheck = process.env.ENFORCE_APP_CHECK === 'true';

// Initialize Firebase Admin SDK with bucket fallback
if (!admin.apps.length) {
  admin.initializeApp({
    storageBucket: getStorageBucketName(),
  });
}

/**
 * Health Check endpoint to verify Cloud Functions runtime and emulator operation.
 */
export const healthCheck = onRequest((req, res) => {
  res.status(200).json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    service: 'siyar-al-sahaba-functions',
    appCheckEnforced: enforceAppCheck,
  });
});

/**
 * Callable function to assign or revoke admin custom claims.
 * Security: Strictly enforces that ONLY an existing verified admin can invoke this function.
 * Hardened: Enforces self-revocation protection and generates authoritative server-side audit logs.
 */
export const setAdminRole = onCall({ enforceAppCheck }, async (request) => {
  // 1. Verify caller authentication
  if (!request.auth) {
    throw new HttpsError(
      'unauthenticated',
      'The request must be authenticated to invoke admin management.'
    );
  }

  // 2. Verify caller has admin claim
  const callerIsAdmin = request.auth.token.admin === true;
  if (!callerIsAdmin) {
    throw new HttpsError(
      'permission-denied',
      'Only existing administrators may assign or revoke admin privileges.'
    );
  }

  const { targetUid, isAdmin } = request.data as { targetUid?: string; isAdmin?: boolean };

  if (!targetUid || typeof targetUid !== 'string' || targetUid.trim() === '') {
    throw new HttpsError(
      'invalid-argument',
      'A valid targetUid must be provided.'
    );
  }

  const cleanTargetUid = targetUid.trim();

  // 3. Self-revocation protection (SEC-FIND-09)
  if (cleanTargetUid === request.auth.uid && isAdmin === false) {
    throw new HttpsError(
      'failed-precondition',
      'Administrators cannot revoke their own administrative privileges.'
    );
  }

  try {
    // 4. Set custom claims
    await admin.auth().setCustomUserClaims(cleanTargetUid, {
      admin: isAdmin === true,
      updatedAt: new Date().toISOString(),
    });

    // 5. Authoritative Server-Side Audit Logging (SEC-FIND-01)
    const action = isAdmin === true ? 'GRANT_ADMIN' : 'REVOKE_ADMIN';
    await admin.firestore().collection('audit_logs').add({
      actorUid: request.auth.uid,
      actorEmail: request.auth.token.email || '',
      action,
      targetCollection: 'users',
      entityType: 'admin_role',
      entityId: cleanTargetUid,
      targetDocId: cleanTargetUid,
      summary: `Admin ${action === 'GRANT_ADMIN' ? 'granted' : 'revoked'} admin role for user ${cleanTargetUid}`,
      timestamp: FieldValue.serverTimestamp(),
      details: {
        targetUid: cleanTargetUid,
        granted: isAdmin === true,
        mutatedBy: request.auth.uid,
      },
      metadata: {
        targetUid: cleanTargetUid,
        granted: isAdmin === true,
        mutatedBy: request.auth.uid,
      },
    });

    return {
      success: true,
      targetUid: cleanTargetUid,
      adminStatus: isAdmin === true,
      message: `Admin role successfully ${isAdmin === true ? 'granted to' : 'revoked from'} user ${cleanTargetUid}.`,
    };
  } catch (error: any) {
    if (error instanceof HttpsError) throw error;
    throw new HttpsError('internal', `Failed to update custom claims: ${error.message}`);
  }
});

/**
 * Callable function to look up user account metadata by UID or Email.
 * Security: Strictly enforces that ONLY an existing verified admin can invoke this function.
 * Hardened: Clamps input query length to <= 128 characters to prevent abuse.
 * Returns only non-sensitive account metadata (never passwords, tokens, or credentials).
 */
export const lookupUserAccount = onCall({ enforceAppCheck }, async (request) => {
  // 1. Verify caller authentication
  if (!request.auth) {
    throw new HttpsError(
      'unauthenticated',
      'The request must be authenticated to invoke user lookup.'
    );
  }

  // 2. Verify caller has admin claim
  const callerIsAdmin = request.auth.token.admin === true;
  if (!callerIsAdmin) {
    throw new HttpsError(
      'permission-denied',
      'Only verified administrators may look up user accounts.'
    );
  }

  const { query } = request.data as { query?: string };
  if (!query || typeof query !== 'string' || query.trim() === '') {
    throw new HttpsError(
      'invalid-argument',
      'A valid UID or email query must be provided.'
    );
  }

  const cleanQuery = query.trim();

  // Abuse / Rate-Limit Hardening: Max input length (SEC-FIND-10)
  if (cleanQuery.length > 128) {
    throw new HttpsError(
      'invalid-argument',
      'Lookup query exceeds maximum allowed length of 128 characters.'
    );
  }

  try {
    let userRecord: admin.auth.UserRecord;
    if (cleanQuery.includes('@')) {
      userRecord = await admin.auth().getUserByEmail(cleanQuery);
    } else {
      userRecord = await admin.auth().getUser(cleanQuery);
    }

    // Log the administrative lookup in the audit trail
    await admin.firestore().collection('audit_logs').add({
      actorUid: request.auth.uid,
      actorEmail: request.auth.token.email || '',
      action: 'lookup_user',
      targetCollection: 'users',
      entityType: 'user',
      entityId: userRecord.uid,
      targetDocId: userRecord.uid,
      summary: `Admin looked up user ${userRecord.email || userRecord.uid}`,
      timestamp: FieldValue.serverTimestamp(),
      details: {
        queriedBy: request.auth.uid,
        accountCreatedAt: userRecord.metadata.creationTime,
      },
      metadata: {
        queriedBy: request.auth.uid,
        accountCreatedAt: userRecord.metadata.creationTime,
      },
    });

    // Return strictly sanitized administrative metadata
    return {
      success: true,
      user: {
        uid: userRecord.uid,
        email: userRecord.email || null,
        emailVerified: userRecord.emailVerified,
        displayName: userRecord.displayName || null,
        disabled: userRecord.disabled,
        creationTime: userRecord.metadata.creationTime,
        lastSignInTime: userRecord.metadata.lastSignInTime,
        providerIds: userRecord.providerData.map((p) => p.providerId),
      },
    };
  } catch (error: any) {
    console.error('DEBUG lookupUserAccount error:', error);
    if (error.code === 'auth/user-not-found') {
      throw new HttpsError('not-found', 'لم يتم العثور على المستخدم.');
    }
    if (error instanceof HttpsError) throw error;
    throw new HttpsError('internal', `Failed to lookup user: ${error?.message || error}`);
  }
});


export const onUserDeleted = identity.onUserDeleted(async (event: identity.AuthEvent<identity.User>) => {
  const user = event.data;
  const uid = user?.uid;
  if (!uid || typeof uid !== 'string' || uid.trim() === '') return;

  const cleanUid = uid.trim();
  const db = admin.firestore();
  const userDocRef = db.collection('users').doc(cleanUid);

  try {
    await db.recursiveDelete(userDocRef);
    console.log(`Successfully cleaned up user data tree for deleted user: ${cleanUid}`);
  } catch (error: any) {
    console.error(`Failed to clean up user data for deleted user ${cleanUid}:`, error);
  }
});

/**
 * Callable function to securely validate quiz answers and record progress.
 * Security: Answer keys are stored in a restricted subcollection not readable by clients.
 * This server endpoint evaluates the answers, calculates the score, updates user progress,
 * and returns detailed feedback to the child.
 */
export const submitQuizAnswers = onCall({ enforceAppCheck }, async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      'unauthenticated',
      'يجب تسجيل الدخول لتسجيل نتيجة الاختبار.'
    );
  }

  const { quizId, lessonId, answers, submissionId } = request.data as {
    quizId?: string;
    lessonId?: string;
    answers?: Record<string, number>;
    submissionId?: string;
  };

  if (!quizId || typeof quizId !== 'string' || quizId.trim() === '') {
    throw new HttpsError('invalid-argument', 'معرف الاختبار غير صحيح.');
  }
  if (!lessonId || typeof lessonId !== 'string' || lessonId.trim() === '') {
    throw new HttpsError('invalid-argument', 'معرف الدرس غير صحيح.');
  }
  if (!answers || typeof answers !== 'object') {
    throw new HttpsError('invalid-argument', 'إجابات الاختبار غير صحيحة.');
  }

  const cleanQuizId = quizId.trim();
  const cleanLessonId = lessonId.trim();
  const cleanSubmissionId =
    typeof submissionId === 'string' && submissionId.trim().length > 0
      ? submissionId.trim()
      : null;

  const callerUid = request.auth.uid;
  const db = admin.firestore();

  try {
    const progressRef = db
      .collection('users')
      .doc(callerUid)
      .collection('learning_progress')
      .doc(cleanLessonId);

    // 1. Idempotency Guard: return cached result if this exact submission was already processed
    if (cleanSubmissionId) {
      const submissionRef = progressRef.collection('submissions').doc(cleanSubmissionId);
      const existingSubmission = await submissionRef.get();
      if (existingSubmission.exists) {
        const subData = existingSubmission.data() || {};
        return {
          score: subData.score ?? 0,
          totalQuestions: subData.totalQuestions ?? 0,
          percentage: subData.percentage ?? 0,
          isPassed: subData.isPassed ?? false,
          bestScore: subData.bestScore ?? 0,
          attemptsCount: subData.attemptsCount ?? 0,
          passedAttemptsCount: subData.passedAttemptsCount ?? 0,
          highScoreAttemptsCount: subData.highScoreAttemptsCount ?? 0,
          results: subData.results ?? [],
          isIdempotentReplay: true,
        };
      }
    }

    // 2. Fetch authoritative answer keys from restricted subcollection
    const answersSnap = await db
      .collection('children_learning_quizzes')
      .doc(cleanQuizId)
      .collection('answers')
      .get();

    if (answersSnap.empty) {
      throw new HttpsError('not-found', 'لم يتم العثور على مفتاح إجابات الاختبار.');
    }

    let score = 0;
    const totalQuestions = answersSnap.size;
    const results: Array<{
      questionId: string;
      correctChoiceIndex: number;
      userChoiceIndex: number | null;
      isCorrect: boolean;
      explanation?: string;
    }> = [];

    for (const doc of answersSnap.docs) {
      const questionId = doc.id;
      const data = doc.data();
      const correctChoiceIndex = data.correctChoiceIndex as number;
      const explanation = (data.explanation as string) || undefined;
      const userChoice = typeof answers[questionId] === 'number' ? answers[questionId] : null;
      const isCorrect = userChoice === correctChoiceIndex;

      if (isCorrect) {
        score++;
      }

      results.push({
        questionId,
        correctChoiceIndex,
        userChoiceIndex: userChoice,
        isCorrect,
        explanation,
      });
    }

    // 3. Fetch quiz document for optional passingScore
    const quizDoc = await db.collection('children_learning_quizzes').doc(cleanQuizId).get();
    const quizData = quizDoc.data() || {};
    const passingScore = typeof quizData.passingScore === 'number' ? quizData.passingScore : null;
    const isPassed = passingScore !== null ? score >= passingScore : score >= 5;

    // 4. Precondition check: verify video completion
    const existingProgress = await progressRef.get();
    if (!existingProgress.exists || existingProgress.data()?.isVideoCompleted !== true) {
      throw new HttpsError(
        'failed-precondition',
        'يجب إكمال مشاهدة الدرس أولاً قبل تقديم الاختبار.'
      );
    }

    const exData = existingProgress.data() || {};
    const exBest = typeof exData.bestScore === 'number' ? exData.bestScore : 0;
    const bestScore = Math.max(exBest, score);
    const exAttempts = typeof exData.attemptsCount === 'number' ? exData.attemptsCount : 0;
    const attemptsCount = exAttempts + 1;

    const exPassed =
      typeof exData.passedAttemptsCount === 'number'
        ? exData.passedAttemptsCount
        : (exData.quizCompleted && exBest >= 5 ? 1 : 0);
    const passedAttemptsCount = exPassed + (score >= 5 ? 1 : 0);

    const exHigh =
      typeof exData.highScoreAttemptsCount === 'number'
        ? exData.highScoreAttemptsCount
        : (exData.quizCompleted && exBest >= 8 ? 1 : 0);
    const highScoreAttemptsCount = exHigh + (score >= 8 ? 1 : 0);

    const percentage = totalQuestions > 0 ? Math.round((score / totalQuestions) * 100) : 0;

    const batch = db.batch();
    batch.set(
      progressRef,
      {
        lessonId: cleanLessonId,
        quizStarted: true,
        quizCompleted: true,
        latestScore: score,
        bestScore,
        attemptsCount,
        passedAttemptsCount,
        highScoreAttemptsCount,
        quizCompletedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    if (cleanSubmissionId) {
      const submissionRef = progressRef.collection('submissions').doc(cleanSubmissionId);
      batch.set(submissionRef, {
        submissionId: cleanSubmissionId,
        quizId: cleanQuizId,
        score,
        totalQuestions,
        percentage,
        isPassed,
        bestScore,
        attemptsCount,
        passedAttemptsCount,
        highScoreAttemptsCount,
        results,
        submittedAt: FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    return {
      score,
      totalQuestions,
      percentage,
      isPassed,
      bestScore,
      attemptsCount,
      passedAttemptsCount,
      highScoreAttemptsCount,
      results,
    };
  } catch (error: any) {
    if (error instanceof HttpsError) throw error;
    console.error('DEBUG submitQuizAnswers error:', error);
    throw new HttpsError('internal', `Failed to submit quiz: ${error?.message || error}`);
  }
});
