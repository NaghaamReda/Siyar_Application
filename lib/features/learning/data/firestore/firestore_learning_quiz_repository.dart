import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/learning_quiz.dart';
import '../../domain/learning_quiz_repository.dart';
import '../../domain/quiz_question.dart';
import 'learning_quiz_dto.dart';
import 'quiz_question_dto.dart';

/// Firestore implementation for [LearningQuizRepository].
class FirestoreLearningQuizRepository implements LearningQuizRepository {
  final FirebaseFirestore _firestore;

  FirestoreLearningQuizRepository([FirebaseFirestore? firestore])
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('children_learning_quizzes');

  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async {
    final snap = await _collection
        .where('lessonId', isEqualTo: lessonId)
        .limit(1)
        .get();

    return snap.docs.isNotEmpty
        ? LearningQuizDto.fromSnapshot(snap.docs.first)
        : null;
  }

  @override
  Future<LearningQuiz?> getQuizById(String quizId) async {
    final doc = await _collection.doc(quizId).get();
    return doc.exists ? LearningQuizDto.fromSnapshot(doc) : null;
  }

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async {
    final snap = await _collection
        .doc(quizId)
        .collection('questions')
        .orderBy('sortOrder')
        .get();

    return snap.docs.map(QuizQuestionDto.fromSnapshot).toList();
  }

  @override
  Stream<LearningQuiz?> watchQuizByLessonId(String lessonId) {
    return _collection
        .where('lessonId', isEqualTo: lessonId)
        .limit(1)
        .snapshots()
        .map(
          (snap) => snap.docs.isNotEmpty
              ? LearningQuizDto.fromSnapshot(snap.docs.first)
              : null,
        );
  }

  @override
  Stream<List<QuizQuestion>> watchQuestionsForQuiz(String quizId) {
    return _collection
        .doc(quizId)
        .collection('questions')
        .orderBy('sortOrder')
        .snapshots()
        .map((snap) => snap.docs.map(QuizQuestionDto.fromSnapshot).toList());
  }

  /// Admin mutation: saves a quiz.
  Future<void> saveQuiz(LearningQuiz quiz) async {
    await _collection.doc(quiz.id).set(
      LearningQuizDto.toMap(quiz),
      SetOptions(merge: true),
    );
  }

  /// Admin mutation: saves a question and separates the answer key into the protected subcollection.
  Future<void> saveQuestionWithSecureAnswerKey(QuizQuestion question) async {
    final batch = _firestore.batch();

    // 1. Public question (no correctChoiceIndex)
    final questionRef = _collection
        .doc(question.quizId)
        .collection('questions')
        .doc(question.id);
    batch.set(
      questionRef,
      {
        'id': question.id,
        'quizId': question.quizId,
        'questionText': question.questionText,
        'choices': question.choices,
        'sortOrder': question.sortOrder,
      },
      SetOptions(merge: true),
    );

    // 2. Protected answer key (accessible only to Admin / Cloud Functions)
    final answerRef = _collection
        .doc(question.quizId)
        .collection('answers')
        .doc(question.id);
    batch.set(
      answerRef,
      {
        'id': question.id,
        'quizId': question.quizId,
        'correctChoiceIndex': question.correctChoiceIndex,
        if (question.explanation != null) 'explanation': question.explanation,
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  /// Admin mutation: deletes a quiz.
  Future<void> deleteQuiz(String quizId) async {
    await _collection.doc(quizId).delete();
  }
}
