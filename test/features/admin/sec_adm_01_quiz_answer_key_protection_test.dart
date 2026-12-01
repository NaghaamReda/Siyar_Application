import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/admin/data/firestore_admin_children_learning_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/firestore_learning_quiz_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/quiz_question_dto.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';

void main() {
  group('SEC-ADM-01: Quiz Answer Key Protection Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late FirestoreAdminChildrenLearningRepository adminRepo;
    late FirestoreLearningQuizRepository publicRepo;

    const quizId = 'quiz-test-101';
    final sampleQuestion = QuizQuestion(
      id: 'q-sample-1',
      quizId: quizId,
      questionText: 'من هو أول الخلفاء الراشدين رضي الله عنهم؟',
      choices: const [
        'أبو بكر الصديق',
        'عمر بن الخطاب',
        'عثمان بن عفان',
        'علي بن أبي طالب',
      ],
      correctChoiceIndex: 0,
      explanation: 'أول الخلفاء الراشدين وصاحب رسول الله في الغار هو أبو بكر الصديق رضي الله عنه.',
      sortOrder: 1,
    );

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      adminRepo = FirestoreAdminChildrenLearningRepository(
        firestore: fakeFirestore,
      );
      publicRepo = FirestoreLearningQuizRepository(fakeFirestore);
    });

    test('Test A: Admin question save strictly omits correctChoiceIndex from questions collection', () async {
      await adminRepo.saveQuestion(
        quizId,
        sampleQuestion,
        actorUid: 'admin-uid-1',
        actorEmail: 'admin@siyar.local',
      );

      final questionDoc = await fakeFirestore
          .collection('children_learning_quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(sampleQuestion.id)
          .get();

      expect(questionDoc.exists, isTrue);
      final questionData = questionDoc.data()!;

      // CRITICAL ASSERTION: The public question document MUST NOT expose the answer key
      expect(
        questionData.containsKey('correctChoiceIndex'),
        isFalse,
        reason: 'Public question document must not contain correctChoiceIndex',
      );
      expect(questionData['correctChoiceIndex'], isNull);

      // Verify participant-safe fields are intact
      expect(questionData['id'], sampleQuestion.id);
      expect(questionData['quizId'], quizId);
      expect(questionData['questionText'], sampleQuestion.questionText);
      expect(questionData['choices'], equals(sampleQuestion.choices));
      expect(questionData['sortOrder'], sampleQuestion.sortOrder);
      expect(questionData['explanation'], sampleQuestion.explanation);
    });

    test('Test B: Protected answers subcollection strictly contains authoritative correctChoiceIndex', () async {
      await adminRepo.saveQuestion(
        quizId,
        sampleQuestion,
        actorUid: 'admin-uid-1',
        actorEmail: 'admin@siyar.local',
      );

      final answerDoc = await fakeFirestore
          .collection('children_learning_quizzes')
          .doc(quizId)
          .collection('answers')
          .doc(sampleQuestion.id)
          .get();

      expect(answerDoc.exists, isTrue);
      final answerData = answerDoc.data()!;

      // The authoritative answer key is preserved under the protected answers subcollection
      expect(answerData['correctChoiceIndex'], equals(0));
      expect(answerData['questionId'], equals(sampleQuestion.id));
      expect(answerData['quizId'], equals(quizId));
    });

    test('Test C: Public quiz repository deserialization never exposes answer key to clients', () async {
      // Seed question via admin repository
      await adminRepo.saveQuestion(
        quizId,
        sampleQuestion,
        actorUid: 'admin-uid-1',
        actorEmail: 'admin@siyar.local',
      );

      // Public client queries the quiz questions
      final publicQuestions = await publicRepo.getQuestionsForQuiz(quizId);

      expect(publicQuestions.length, 1);
      final publicQ = publicQuestions.first;

      // Participant client question object MUST NOT possess correctChoiceIndex
      expect(
        publicQ.correctChoiceIndex,
        isNull,
        reason:
            'Public student client entity must have null correctChoiceIndex',
      );
      expect(
        publicQ.correctChoiceText,
        isNull,
        reason: 'Public student client cannot access correctChoiceText getter',
      );
      expect(publicQ.questionText, sampleQuestion.questionText);
      expect(publicQ.choices, equals(sampleQuestion.choices));
    });

    test('Test D: Serialization via QuizQuestionDto strictly omits answer key from JSON/Map representation', () {
      final publicMap = QuizQuestionDto.toMap(sampleQuestion);
      final aliasMap = QuizQuestionDto.toPublicMap(sampleQuestion);

      expect(publicMap.containsKey('correctChoiceIndex'), isFalse);
      expect(publicMap['correctChoiceIndex'], isNull);

      expect(aliasMap.containsKey('correctChoiceIndex'), isFalse);
      expect(aliasMap['correctChoiceIndex'], isNull);
    });

    test('Test F: Admin read path retrieves both questions and protected answers for editorial viewing', () async {
      // Save question with answer key
      await adminRepo.saveQuestion(
        quizId,
        sampleQuestion,
        actorUid: 'admin-uid-1',
        actorEmail: 'admin@siyar.local',
      );

      // Admin reads questions for editing in Admin Dashboard
      final adminQuestions = await adminRepo.getQuestionsForQuiz(quizId);

      expect(adminQuestions.length, 1);
      final adminQ = adminQuestions.first;

      // Admin path successfully hydrates the protected answer key
      expect(adminQ.correctChoiceIndex, equals(0));
      expect(adminQ.correctChoiceText, equals('أبو بكر الصديق'));
    });

    test('Test G: Server-side scoring contract verification against protected answers subcollection', () async {
      await adminRepo.saveQuestion(
        quizId,
        sampleQuestion,
        actorUid: 'admin-uid-1',
        actorEmail: 'admin@siyar.local',
      );

      // Simulate submitQuizAnswers Cloud Function reading from restricted answers subcollection
      final answersSnap = await fakeFirestore
          .collection('children_learning_quizzes')
          .doc(quizId)
          .collection('answers')
          .get();

      expect(answersSnap.docs.length, 1);
      final answerDoc = answersSnap.docs.first;
      final authoritativeAnswer = answerDoc.data()['correctChoiceIndex'] as int;

      // User submitted answer 0 (correct)
      final userAnswersCorrect = {'q-sample-1': 0};
      expect(userAnswersCorrect['q-sample-1'], equals(authoritativeAnswer));

      // User submitted answer 1 (wrong)
      final userAnswersWrong = {'q-sample-1': 1};
      expect(
        userAnswersWrong['q-sample-1'],
        isNot(equals(authoritativeAnswer)),
      );
    });

    test('Test H: Negative write test: saving question via public repo also decouples answer key', () async {
      await publicRepo.saveQuestionWithSecureAnswerKey(sampleQuestion);

      final questionDoc = await fakeFirestore
          .collection('children_learning_quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(sampleQuestion.id)
          .get();

      expect(questionDoc.data()!.containsKey('correctChoiceIndex'), isFalse);

      final answerDoc = await fakeFirestore
          .collection('children_learning_quizzes')
          .doc(quizId)
          .collection('answers')
          .doc(sampleQuestion.id)
          .get();

      expect(answerDoc.data()!['correctChoiceIndex'], equals(0));
    });
  });
}
