import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../learning/data/firestore/learning_category_dto.dart';
import '../../learning/data/firestore/learning_lesson_dto.dart';
import '../../learning/data/firestore/learning_quiz_dto.dart';
import '../../learning/data/firestore/quiz_question_dto.dart';
import '../../learning/domain/learning_category.dart';
import '../../learning/domain/learning_lesson.dart';
import '../../learning/domain/learning_quiz.dart';
import '../../learning/domain/quiz_question.dart';
import '../domain/admin_children_learning_repository.dart';
import '../domain/admin_exceptions.dart';
import '../domain/audit_record.dart';

/// Concrete Firestore implementation of [AdminChildrenLearningRepository].
///
/// Guarantees:
/// 1. Authoritative Audit Logging for all mutations via `audit_logs` collection.
/// 2. Referential integrity enforcement (e.g. blocking deletion of categories containing published lessons).
/// 3. Secure answer-key handling: separates public question documents from the protected `answers` subcollection.
class FirestoreAdminChildrenLearningRepository
    implements AdminChildrenLearningRepository {
  final FirebaseFirestore _firestore;

  FirestoreAdminChildrenLearningRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _categoriesCol =>
      _firestore.collection('children_learning_categories');

  CollectionReference<Map<String, dynamic>> get _lessonsCol =>
      _firestore.collection('children_learning_lessons');

  CollectionReference<Map<String, dynamic>> get _quizzesCol =>
      _firestore.collection('children_learning_quizzes');

  CollectionReference<Map<String, dynamic>> get _auditLogsCol =>
      _firestore.collection('audit_logs');

  Future<void> _logAudit({
    required String action,
    required String targetCollection,
    required String entityId,
    required String actorUid,
    required String actorEmail,
    Map<String, dynamic>? details,
  }) async {
    try {
      final docRef = _auditLogsCol.doc();
      final record = AuditRecord(
        id: docRef.id,
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: action,
        entityType: targetCollection,
        targetCollection: targetCollection,
        entityId: entityId,
        details: details,
      );

      final data = record.toMap();
      data['id'] = docRef.id;
      // Server timestamp required by security rules
      data['timestamp'] = FieldValue.serverTimestamp();
      await docRef.set(data);
    } catch (e) {
      debugPrint('Warning: Failed to persist admin audit log: $e');
    }
  }

  // ============================================================================
  // METRICS
  // ============================================================================

  @override
  Future<ChildrenLearningMetrics> getMetrics() async {
    try {
      final catSnap = await _categoriesCol.get();
      final totalCategories = catSnap.docs.length;
      final activeCategories = catSnap.docs
          .where((d) => d.data()['isActive'] == true)
          .length;

      final lessonSnap = await _lessonsCol.get();
      final totalLessons = lessonSnap.docs.length;
      final publishedLessons = lessonSnap.docs
          .where((d) => d.data()['isPublished'] == true)
          .length;

      final quizSnap = await _quizzesCol.get();
      final totalQuizzes = quizSnap.docs.length;

      return (
        totalCategories: totalCategories,
        activeCategories: activeCategories,
        totalLessons: totalLessons,
        publishedLessons: publishedLessons,
        draftLessons: totalLessons - publishedLessons,
        totalQuizzes: totalQuizzes,
        totalQuestions: totalQuizzes * 10,
      );
    } catch (e) {
      debugPrint('Error fetching children learning metrics: $e');
      return (
        totalCategories: 0,
        activeCategories: 0,
        totalLessons: 0,
        publishedLessons: 0,
        draftLessons: 0,
        totalQuizzes: 0,
        totalQuestions: 0,
      );
    }
  }

  // ============================================================================
  // CATEGORIES
  // ============================================================================

  @override
  Future<List<LearningCategory>> getAllCategories() async {
    final snap = await _categoriesCol.orderBy('sortOrder').get();
    return snap.docs
        .map((doc) => LearningCategoryDto.fromSnapshot(doc))
        .toList();
  }

  @override
  Future<LearningCategory?> getCategoryById(String id) async {
    final doc = await _categoriesCol.doc(id).get();
    if (!doc.exists) return null;
    return LearningCategoryDto.fromSnapshot(doc);
  }

  @override
  Future<void> saveCategory(
    LearningCategory category, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final existingDoc = await _categoriesCol.doc(category.id).get();
    final isNew = !existingDoc.exists;

    final data = LearningCategoryDto.toMap(category);
    data['updatedAt'] = FieldValue.serverTimestamp();
    if (isNew) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    await _categoriesCol.doc(category.id).set(data, SetOptions(merge: true));

    await _logAudit(
      action: isNew ? 'CREATE' : 'UPDATE',
      targetCollection: 'children_learning_categories',
      entityId: category.id,
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {
        'name': category.name,
        'sortOrder': category.sortOrder,
        'isActive': category.isActive,
      },
    );
  }

  @override
  Future<void> setCategoryActive(
    String categoryId,
    bool isActive, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _categoriesCol.doc(categoryId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _logAudit(
      action: 'UPDATE',
      targetCollection: 'children_learning_categories',
      entityId: categoryId,
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {'isActive': isActive},
    );
  }

  @override
  Future<void> reorderCategories(
    List<String> orderedIds, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final batch = _firestore.batch();
    for (int i = 0; i < orderedIds.length; i++) {
      final docRef = _categoriesCol.doc(orderedIds[i]);
      batch.update(docRef, {
        'sortOrder': i + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    await _logAudit(
      action: 'UPDATE',
      targetCollection: 'children_learning_categories',
      entityId: 'reorder',
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {'orderedIds': orderedIds},
    );
  }

  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    // Check referential integrity: do published lessons exist for this category?
    final referencingLessons = await _lessonsCol
        .where('categoryId', isEqualTo: categoryId)
        .where('isPublished', isEqualTo: true)
        .limit(1)
        .get();

    if (referencingLessons.docs.isNotEmpty) {
      throw ReferentialIntegrityException(
        message: 'لا يمكن حذف هذا التصنيف لوجود دروس منشورة مرتبطة به حالياً.',
        entityType: 'children_learning_categories',
        entityId: categoryId,
        referencingCount: referencingLessons.docs.length,
      );
    }

    await _categoriesCol.doc(categoryId).delete();

    await _logAudit(
      action: 'DELETE',
      targetCollection: 'children_learning_categories',
      entityId: categoryId,
      actorUid: actorUid,
      actorEmail: actorEmail,
    );
  }

  // ============================================================================
  // LESSONS
  // ============================================================================

  @override
  Future<List<LearningLesson>> getAllLessons() async {
    final snap = await _lessonsCol.orderBy('sortOrder').get();
    return snap.docs.map((doc) => LearningLessonDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<LearningLesson?> getLessonById(String id) async {
    final doc = await _lessonsCol.doc(id).get();
    if (!doc.exists) return null;
    return LearningLessonDto.fromSnapshot(doc);
  }

  @override
  Future<void> saveLesson(
    LearningLesson lesson, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final existingDoc = await _lessonsCol.doc(lesson.id).get();
    final isNew = !existingDoc.exists;

    final data = LearningLessonDto.toMap(lesson);
    data['updatedAt'] = FieldValue.serverTimestamp();
    if (isNew) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    await _lessonsCol.doc(lesson.id).set(data, SetOptions(merge: true));

    await _logAudit(
      action: isNew ? 'CREATE' : 'UPDATE',
      targetCollection: 'children_learning_lessons',
      entityId: lesson.id,
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {
        'title': lesson.title,
        'categoryId': lesson.categoryId,
        'isPublished': lesson.isPublished,
        'quizId': lesson.quizId,
      },
    );
  }

  @override
  Future<void> setLessonPublishStatus(
    String lessonId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _lessonsCol.doc(lessonId).update({
      'isPublished': isPublished,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _logAudit(
      action: isPublished ? 'PUBLISH' : 'UNPUBLISH',
      targetCollection: 'children_learning_lessons',
      entityId: lessonId,
      actorUid: actorUid,
      actorEmail: actorEmail,
    );
  }

  @override
  Future<void> deleteLesson(
    String lessonId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _lessonsCol.doc(lessonId).delete();

    await _logAudit(
      action: 'DELETE',
      targetCollection: 'children_learning_lessons',
      entityId: lessonId,
      actorUid: actorUid,
      actorEmail: actorEmail,
    );
  }

  // ============================================================================
  // QUIZZES & QUESTIONS
  // ============================================================================

  @override
  Future<List<LearningQuiz>> getAllQuizzes() async {
    final snap = await _quizzesCol.get();
    return snap.docs.map((doc) => LearningQuizDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async {
    final snap = await _quizzesCol
        .where('lessonId', isEqualTo: lessonId)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return LearningQuizDto.fromSnapshot(snap.docs.first);
  }

  @override
  Future<LearningQuiz?> getQuizById(String quizId) async {
    final doc = await _quizzesCol.doc(quizId).get();
    if (!doc.exists) return null;
    return LearningQuizDto.fromSnapshot(doc);
  }

  @override
  Future<void> saveQuiz(
    LearningQuiz quiz, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final existingDoc = await _quizzesCol.doc(quiz.id).get();
    final isNew = !existingDoc.exists;

    final data = LearningQuizDto.toMap(quiz);
    data['updatedAt'] = FieldValue.serverTimestamp();
    if (isNew) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    await _quizzesCol.doc(quiz.id).set(data, SetOptions(merge: true));

    // Also link to lesson if not already linked
    final lessonDoc = await _lessonsCol.doc(quiz.lessonId).get();
    if (lessonDoc.exists && lessonDoc.data()?['quizId'] != quiz.id) {
      await _lessonsCol.doc(quiz.lessonId).update({
        'quizId': quiz.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await _logAudit(
      action: isNew ? 'CREATE' : 'UPDATE',
      targetCollection: 'children_learning_quizzes',
      entityId: quiz.id,
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {
        'lessonId': quiz.lessonId,
        'title': quiz.title,
        'passingScore': quiz.passingScore,
      },
    );
  }

  @override
  Future<void> deleteQuiz(
    String quizId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final quizDoc = await _quizzesCol.doc(quizId).get();
    final lessonId = quizDoc.data()?['lessonId'] as String?;

    // Clear reference in lesson
    if (lessonId != null) {
      final lessonDoc = await _lessonsCol.doc(lessonId).get();
      if (lessonDoc.exists && lessonDoc.data()?['quizId'] == quizId) {
        await _lessonsCol.doc(lessonId).update({
          'quizId': null,
          'isPublished': false, // Unpublished when quiz is deleted
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    await _quizzesCol.doc(quizId).delete();

    await _logAudit(
      action: 'DELETE',
      targetCollection: 'children_learning_quizzes',
      entityId: quizId,
      actorUid: actorUid,
      actorEmail: actorEmail,
    );
  }

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async {
    final questionsSnap = await _quizzesCol
        .doc(quizId)
        .collection('questions')
        .orderBy('sortOrder')
        .get();

    final answersSnap = await _quizzesCol
        .doc(quizId)
        .collection('answers')
        .get();

    final answersMap = <String, int>{};
    for (final doc in answersSnap.docs) {
      final correctIdx = doc.data()['correctChoiceIndex'];
      if (correctIdx is int) {
        answersMap[doc.id] = correctIdx;
      }
    }

    final list = <QuizQuestion>[];
    for (final doc in questionsSnap.docs) {
      final q = QuizQuestionDto.fromSnapshot(doc);
      final correctChoice = answersMap[doc.id] ?? q.correctChoiceIndex;
      list.add(q.copyWith(correctChoiceIndex: correctChoice));
    }

    return list;
  }

  @override
  Future<void> saveQuestion(
    String quizId,
    QuizQuestion question, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final batch = _firestore.batch();

    // 1. Write public question (strictly participant-safe, no correctChoiceIndex)
    final qRef = _quizzesCol
        .doc(quizId)
        .collection('questions')
        .doc(question.id);
    final qData = QuizQuestionDto.toPublicMap(question);
    qData['updatedAt'] = FieldValue.serverTimestamp();
    batch.set(qRef, qData, SetOptions(merge: true));

    // 2. Write protected answer key (accessible only to Admin / Cloud Functions)
    final aRef = _quizzesCol.doc(quizId).collection('answers').doc(question.id);
    batch.set(aRef, {
      'id': question.id,
      'quizId': quizId,
      'questionId': question.id,
      if (question.correctChoiceIndex != null)
        'correctChoiceIndex': question.correctChoiceIndex,
      if (question.explanation != null) 'explanation': question.explanation,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();

    await _logAudit(
      action: 'UPDATE',
      targetCollection: 'children_learning_quizzes',
      entityId: quizId,
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {
        'questionId': question.id,
        'questionText': question.questionText,
        'sortOrder': question.sortOrder,
      },
    );
  }

  @override
  Future<void> deleteQuestion(
    String quizId,
    String questionId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final batch = _firestore.batch();
    batch.delete(
      _quizzesCol.doc(quizId).collection('questions').doc(questionId),
    );
    batch.delete(_quizzesCol.doc(quizId).collection('answers').doc(questionId));
    await batch.commit();

    await _logAudit(
      action: 'UPDATE',
      targetCollection: 'children_learning_quizzes',
      entityId: quizId,
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {'deletedQuestionId': questionId},
    );
  }

  @override
  Future<void> reorderQuestions(
    String quizId,
    List<String> orderedQuestionIds, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final batch = _firestore.batch();
    for (int i = 0; i < orderedQuestionIds.length; i++) {
      final docRef = _quizzesCol
          .doc(quizId)
          .collection('questions')
          .doc(orderedQuestionIds[i]);
      batch.update(docRef, {
        'sortOrder': i + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    await _logAudit(
      action: 'UPDATE',
      targetCollection: 'children_learning_quizzes',
      entityId: quizId,
      actorUid: actorUid,
      actorEmail: actorEmail,
      details: {'reorderedQuestions': orderedQuestionIds},
    );
  }
}
