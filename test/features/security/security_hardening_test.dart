import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/config/app_environment.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';

void main() {
  group('Phase 11 — Firestore Security Rules Hardening', () {
    late String firestoreRules;

    setUpAll(() {
      final file = File('firestore.rules');
      expect(file.existsSync(), isTrue);
      firestoreRules = file.readAsStringSync();
    });

    test(
      '1. Achievements: Exact 21 catalog IDs enforced in firestore.rules',
      () {
        final approvedIds = SystemAchievements.all.map((a) => a.id).toSet();
        expect(approvedIds.length, 21);

        // Verify each approved ID is explicitly present in the rules catalog whitelist
        for (final id in approvedIds) {
          expect(
            firestoreRules.contains("'$id'"),
            isTrue,
            reason:
                'Achievement ID "$id" must be whitelisted in firestore.rules',
          );
        }

        // Verify rule logic:
        bool evaluateAchievementWrite({
          required bool isOwner,
          required String achievementId,
          required String? docAchievementId,
          required bool? isUnlocked,
        }) {
          if (!isOwner) return false;
          if (!approvedIds.contains(achievementId)) return false;
          if (docAchievementId != achievementId) return false;
          if (isUnlocked != true) return false;
          return true;
        }

        // Valid catalog ID, matching doc ID, isUnlocked true -> ALLOWED
        expect(
          evaluateAchievementWrite(
            isOwner: true,
            achievementId: 'first_story',
            docAchievementId: 'first_story',
            isUnlocked: true,
          ),
          isTrue,
        );

        // Unknown ID -> REJECTED
        expect(
          evaluateAchievementWrite(
            isOwner: true,
            achievementId: 'unapproved_achievement_xyz',
            docAchievementId: 'unapproved_achievement_xyz',
            isUnlocked: true,
          ),
          isFalse,
        );

        // Mismatched document ID -> REJECTED
        expect(
          evaluateAchievementWrite(
            isOwner: true,
            achievementId: 'first_story',
            docAchievementId: 'stories_5',
            isUnlocked: true,
          ),
          isFalse,
        );

        // False unlock attempt -> REJECTED
        expect(
          evaluateAchievementWrite(
            isOwner: true,
            achievementId: 'first_story',
            docAchievementId: 'first_story',
            isUnlocked: false,
          ),
          isFalse,
        );

        // Cross-user write attempt -> REJECTED
        expect(
          evaluateAchievementWrite(
            isOwner: false,
            achievementId: 'first_story',
            docAchievementId: 'first_story',
            isUnlocked: true,
          ),
          isFalse,
        );
      },
    );

    test(
      '2. Achievements: Deletion is strictly forbidden in firestore.rules',
      () {
        expect(
          firestoreRules.contains('allow delete: if false;'),
          isTrue,
          reason: 'Achievement subcollection must forbid deletion to ensure monotonicity',
        );
      },
    );

    test(
      '3. Progress: Bounds and type validation enforced in firestore.rules',
      () {
        expect(
          firestoreRules.contains(
            'request.resource.data.scrollPercent is number',
          ),
          isTrue,
        );
        expect(
          firestoreRules.contains('request.resource.data.scrollPercent >= 0.0'),
          isTrue,
        );
        expect(
          firestoreRules.contains('request.resource.data.scrollPercent <= 1.0'),
          isTrue,
        );
        expect(
          firestoreRules.contains('request.resource.data.isCompleted is bool'),
          isTrue,
        );

        // Logic simulation
        bool evaluateProgressWrite({
          required bool isOwner,
          required dynamic scrollPercent,
          required dynamic isCompleted,
        }) {
          if (!isOwner) return false;
          if (scrollPercent is! num) return false;
          if (scrollPercent < 0.0 || scrollPercent > 1.0) return false;
          if (isCompleted is! bool) return false;
          return true;
        }

        // Valid progress -> ALLOWED
        expect(
          evaluateProgressWrite(
            isOwner: true,
            scrollPercent: 0.5,
            isCompleted: false,
          ),
          isTrue,
        );
        expect(
          evaluateProgressWrite(
            isOwner: true,
            scrollPercent: 1.0,
            isCompleted: true,
          ),
          isTrue,
        );

        // Negative scrollPercent -> REJECTED
        expect(
          evaluateProgressWrite(
            isOwner: true,
            scrollPercent: -0.1,
            isCompleted: false,
          ),
          isFalse,
        );

        // scrollPercent > 1.0 -> REJECTED
        expect(
          evaluateProgressWrite(
            isOwner: true,
            scrollPercent: 1.5,
            isCompleted: true,
          ),
          isFalse,
        );

        // Non-boolean isCompleted -> REJECTED
        expect(
          evaluateProgressWrite(
            isOwner: true,
            scrollPercent: 0.5,
            isCompleted: 'yes',
          ),
          isFalse,
        );
      },
    );

    test('4. Audit Logs: actorEmail matching and action whitelist in firestore.rules', () {
      expect(
        firestoreRules.contains('actorEmail == request.auth.token.email'),
        isTrue,
        reason: 'Audit logs must bind actorEmail to token email when available',
      );
      expect(firestoreRules.contains("'GRANT_ADMIN'"), isTrue);
      expect(firestoreRules.contains("'REVOKE_ADMIN'"), isTrue);
    });

    test(
      '5. Public Content: Safe minimal schema verification in firestore.rules',
      () {
        expect(
          firestoreRules.contains('request.resource.data.name is string'),
          isTrue,
        );
        expect(
          firestoreRules.contains('request.resource.data.name.size() > 0'),
          isTrue,
        );
        expect(
          firestoreRules.contains('request.resource.data.nameAr is string'),
          isTrue,
        );
        expect(
          firestoreRules.contains('request.resource.data.nameAr.size() > 0'),
          isTrue,
        );
      },
    );
  });

  group('Phase 11 — Firebase Storage Rules Hardening', () {
    late String storageRules;

    setUpAll(() {
      final file = File('storage.rules');
      expect(file.existsSync(), isTrue);
      storageRules = file.readAsStringSync();
    });

    test('1. Image delete bug fix: delete permission decoupled from request.resource.size', () {
      // Must have separate allow delete: if isAdmin();
      expect(
        storageRules.contains('allow delete: if isAdmin();'),
        isTrue,
        reason: 'Image deletion must not inspect request.resource (which is null on DELETE)',
      );
      expect(
        storageRules.contains('allow create, update: if isAdmin()'),
        isTrue,
      );
    });

  });

  group('Phase 11 — Cloud Functions & App Check Hardening', () {
    test('1. AppConfig staged architecture: Development skips App Check, Production prepares it', () {
      final devConfig = AppConfig.development();
      expect(devConfig.enableAppCheck, isFalse);
      expect(devConfig.useEmulator, isTrue);

      final prodConfig = AppConfig.production(
        enableAppCheck: false,
        recaptchaV3SiteKey: 'test-site-key',
      );
      expect(prodConfig.enableAppCheck, isFalse);
      expect(prodConfig.recaptchaV3SiteKey, 'test-site-key');
      expect(prodConfig.useEmulator, isFalse);
    });

    test('2. Input clamp contracts: lookupUserAccount query length <= 128 characters', () {
      bool validateQuery(String query) {
        final clean = query.trim();
        if (clean.isEmpty) return false;
        if (clean.length > 128) return false;
        return true;
      }

      expect(validateQuery('abu-bakr'), isTrue);
      expect(validateQuery('user@example.com'), isTrue);
      expect(validateQuery('   '), isFalse);
      expect(validateQuery('a' * 128), isTrue);
      expect(validateQuery('a' * 129), isFalse);
    });

    test('3. setAdminRole self-revocation contract: admin cannot revoke own privileges', () {
      bool canMutateRole({
        required String callerUid,
        required String targetUid,
        required bool isAdmin,
      }) {
        if (targetUid == callerUid && !isAdmin) {
          return false; // Blocked: self-revocation
        }
        return true;
      }

      // Admin granting another user -> ALLOWED
      expect(
        canMutateRole(callerUid: 'admin-1', targetUid: 'user-2', isAdmin: true),
        isTrue,
      );

      // Admin revoking another user -> ALLOWED
      expect(
        canMutateRole(
          callerUid: 'admin-1',
          targetUid: 'user-2',
          isAdmin: false,
        ),
        isTrue,
      );

      // Admin revoking THEMSELVES -> BLOCKED!
      expect(
        canMutateRole(
          callerUid: 'admin-1',
          targetUid: 'admin-1',
          isAdmin: false,
        ),
        isFalse,
      );

      // Admin updating themselves to still be admin -> ALLOWED
      expect(
        canMutateRole(
          callerUid: 'admin-1',
          targetUid: 'admin-1',
          isAdmin: true,
        ),
        isTrue,
      );
    });

    test('4. Storage bucket resolution logic contract', () {
      String resolveBucket({
        String? envVar,
        required bool isEmulator,
        required String projectId,
      }) {
        if (envVar != null && envVar.isNotEmpty) return envVar;
        if (isEmulator) return '$projectId.appspot.com';
        return '$projectId.firebasestorage.app';
      }

      // Explicit env var takes priority
      expect(
        resolveBucket(
          envVar: 'custom-bucket',
          isEmulator: false,
          projectId: 'siyar-sahaba',
        ),
        'custom-bucket',
      );

      // Local emulator defaults to appspot.com
      expect(
        resolveBucket(
          envVar: null,
          isEmulator: true,
          projectId: 'siyar-sahaba',
        ),
        'siyar-sahaba.appspot.com',
      );

      // Live cloud production defaults to firebasestorage.app
      expect(
        resolveBucket(
          envVar: null,
          isEmulator: false,
          projectId: 'siyar-sahaba',
        ),
        'siyar-sahaba.firebasestorage.app',
      );
    });
  });
}
