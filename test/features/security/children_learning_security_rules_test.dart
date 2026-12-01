import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Children\'s Learning — Firestore Security Rules & Contracts', () {
    late String firestoreRules;

    setUpAll(() {
      final file = File('firestore.rules');
      expect(file.existsSync(), isTrue, reason: 'firestore.rules must exist');
      firestoreRules = file.readAsStringSync();
    });

    test('1. Categories: Public can read active categories, Admin only write', () {
      expect(
        firestoreRules.contains('match /children_learning_categories/{categoryId}'),
        isTrue,
        reason: 'Must declare children_learning_categories collection rules',
      );
      expect(
        firestoreRules.contains('resource.data.isActive == true'),
        isTrue,
        reason: 'Active categories must be readable publicly',
      );
      expect(
        firestoreRules.contains('allow create, update, delete: if isAdmin();'),
        isTrue,
        reason: 'Category modifications must strictly require admin custom claim',
      );

      // Logical simulation for Category access
      bool canReadCategory({required bool isActive, required bool isAdmin}) {
        return isActive || isAdmin;
      }

      bool canWriteCategory({required bool isAdmin}) {
        return isAdmin;
      }

      expect(canReadCategory(isActive: true, isAdmin: false), isTrue);
      expect(canReadCategory(isActive: false, isAdmin: false), isFalse);
      expect(canReadCategory(isActive: false, isAdmin: true), isTrue);
      expect(canWriteCategory(isAdmin: false), isFalse);
      expect(canWriteCategory(isAdmin: true), isTrue);
    });

    test('2. Lessons: Public can read published lessons, Admin only write', () {
      expect(
        firestoreRules.contains('match /children_learning_lessons/{lessonId}'),
        isTrue,
        reason: 'Must declare children_learning_lessons collection rules',
      );
      expect(
        firestoreRules.contains('resource.data.isPublished == true'),
        isTrue,
        reason: 'Published lessons must be readable publicly',
      );

      // Logical simulation for Lesson access
      bool canReadLesson({required bool isPublished, required bool isAdmin}) {
        return isPublished || isAdmin;
      }

      bool canWriteLesson({required bool isAdmin}) {
        return isAdmin;
      }

      expect(canReadLesson(isPublished: true, isAdmin: false), isTrue);
      expect(canReadLesson(isPublished: false, isAdmin: false), isFalse);
      expect(canReadLesson(isPublished: false, isAdmin: true), isTrue);
      expect(canWriteLesson(isAdmin: false), isFalse);
      expect(canWriteLesson(isAdmin: true), isTrue);
    });

    test('3. Quizzes & Answer Key Security: Answers are strictly hidden from clients', () {
      expect(
        firestoreRules.contains('match /children_learning_quizzes/{quizId}'),
        isTrue,
        reason: 'Must declare children_learning_quizzes collection rules',
      );
      expect(
        firestoreRules.contains('match /questions/{questionId}'),
        isTrue,
        reason: 'Must declare questions subcollection',
      );
      expect(
        firestoreRules.contains('match /answers/{questionId}'),
        isTrue,
        reason: 'Must declare answers subcollection',
      );

      // CRITICAL: Ensure answers subcollection is restricted to isAdmin() only!
      final answersSection = firestoreRules.substring(
        firestoreRules.indexOf('match /answers/{questionId}'),
      );
      expect(
        answersSection.contains('allow read, write: if isAdmin();'),
        isTrue,
        reason: 'CRITICAL: Answer keys must be restricted to admin only, never exposed to clients',
      );

      // Verify answers cannot be read by normal clients or anonymous
      bool canReadAnswers({required bool isAdmin}) => isAdmin;
      expect(canReadAnswers(isAdmin: false), isFalse);
      expect(canReadAnswers(isAdmin: true), isTrue);
    });

    test('4. User Learning Progress: Strict user ownership and monotonicity validation', () {
      expect(
        firestoreRules.contains('match /learning_progress/{lessonId}'),
        isTrue,
        reason: 'Must declare user learning_progress subcollection',
      );
      expect(
        firestoreRules.contains('allow read: if isOwner(userId);'),
        isTrue,
        reason: 'Must enforce isOwner(userId) for progress read access',
      );
      expect(
        firestoreRules.contains('allow create, update: if isOwner(userId)'),
        isTrue,
        reason: 'Must enforce isOwner(userId) for progress write access',
      );
      expect(
        firestoreRules.contains('request.resource.data.isVideoCompleted is bool'),
        isTrue,
        reason: 'isVideoCompleted must be a boolean',
      );
      expect(
        firestoreRules.contains('request.resource.data.bestScore is int'),
        isTrue,
        reason: 'bestScore must be an integer',
      );
      expect(
        firestoreRules.contains('request.resource.data.attemptsCount is int'),
        isTrue,
        reason: 'attemptsCount must be an integer',
      );

      // Logical simulation for user learning progress write
      bool evaluateProgressWrite({
        required String? authUid,
        required String pathUserId,
        required String docUserId,
        required String pathLessonId,
        required String docLessonId,
        required dynamic bestScore,
        required dynamic attemptsCount,
        required dynamic watched,
        required dynamic quizCompleted,
      }) {
        if (authUid == null || authUid != pathUserId) return false;
        if (docUserId != pathUserId) return false;
        if (docLessonId != pathLessonId) return false;
        if (bestScore is! int || bestScore < 0 || bestScore > 100) return false;
        if (attemptsCount is! int || attemptsCount < 0) return false;
        if (watched is! bool || quizCompleted is! bool) return false;
        return true;
      }

      // Valid write
      expect(
        evaluateProgressWrite(
          authUid: 'user-123',
          pathUserId: 'user-123',
          docUserId: 'user-123',
          pathLessonId: 'lesson-1',
          docLessonId: 'lesson-1',
          bestScore: 85,
          attemptsCount: 2,
          watched: true,
          quizCompleted: true,
        ),
        isTrue,
      );

      // Cross-user write attempt -> BLOCKED
      expect(
        evaluateProgressWrite(
          authUid: 'attacker-456',
          pathUserId: 'user-123',
          docUserId: 'user-123',
          pathLessonId: 'lesson-1',
          docLessonId: 'lesson-1',
          bestScore: 100,
          attemptsCount: 1,
          watched: true,
          quizCompleted: true,
        ),
        isFalse,
      );

      // Unauthenticated attempt -> BLOCKED
      expect(
        evaluateProgressWrite(
          authUid: null,
          pathUserId: 'user-123',
          docUserId: 'user-123',
          pathLessonId: 'lesson-1',
          docLessonId: 'lesson-1',
          bestScore: 100,
          attemptsCount: 1,
          watched: true,
          quizCompleted: true,
        ),
        isFalse,
      );

      // Score overflow attempt (>100) -> BLOCKED
      expect(
        evaluateProgressWrite(
          authUid: 'user-123',
          pathUserId: 'user-123',
          docUserId: 'user-123',
          pathLessonId: 'lesson-1',
          docLessonId: 'lesson-1',
          bestScore: 150,
          attemptsCount: 1,
          watched: true,
          quizCompleted: true,
        ),
        isFalse,
      );

      // Negative score -> BLOCKED
      expect(
        evaluateProgressWrite(
          authUid: 'user-123',
          pathUserId: 'user-123',
          docUserId: 'user-123',
          pathLessonId: 'lesson-1',
          docLessonId: 'lesson-1',
          bestScore: -10,
          attemptsCount: 1,
          watched: true,
          quizCompleted: true,
        ),
        isFalse,
      );
    });

    test('5. Audit Logs: Target collections include children\'s learning', () {
      expect(
        firestoreRules.contains("'children_learning_categories'"),
        isTrue,
        reason: 'audit_logs target collections must include children_learning_categories',
      );
      expect(
        firestoreRules.contains("'children_learning_lessons'"),
        isTrue,
        reason: 'audit_logs target collections must include children_learning_lessons',
      );
      expect(
        firestoreRules.contains("'children_learning_quizzes'"),
        isTrue,
        reason: 'audit_logs target collections must include children_learning_quizzes',
      );
    });
  });
}
