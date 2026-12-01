import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_failure.dart';

void main() {
  group('AuthFailure Domain & Localization QA', () {
    test(
      '1. AuthFailure classes produce valid, user-friendly Arabic messages',
      () {
        expect(
          const InvalidCredentialsFailure().toArabicMessage(),
          equals('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
        );
        expect(
          const EmailAlreadyInUseFailure().toArabicMessage(),
          equals('البريد الإلكتروني مستخدم بالفعل في حساب آخر.'),
        );
        expect(
          const WeakPasswordFailure().toArabicMessage(),
          equals('كلمة المرور ضعيفة جدًا؛ يرجى اختيار كلمة مرور أطول وأقوى.'),
        );
        expect(
          const CredentialAlreadyLinkedFailure().toArabicMessage(),
          contains('بيانات تسجيل الدخول هذه مرتبطة بالفعل بحساب آخر'),
        );
        expect(
          const AuthCancelledFailure().toArabicMessage(),
          equals('تم إلغاء عملية تسجيل الدخول.'),
        );
        expect(
          const AuthNetworkFailure().toArabicMessage(),
          equals(
            'تعذر الاتصال بالشبكة؛ يرجى التحقق من اتصالك بالإنترنت والمحاولة مجددًا.',
          ),
        );
        expect(
          const UserDisabledFailure().toArabicMessage(),
          equals('تم تعطيل هذا الحساب. يرجى مراجعة إدارة التطبيق.'),
        );
        expect(
          const ServerAuthFailure().toArabicMessage(),
          equals('حدث خطأ في خادم المصادقة؛ يرجى المحاولة مرة أخرى لاحقًا.'),
        );
      },
    );

    test('2. AuthFailure toString preserves runtime type and details', () {
      const failure = InvalidCredentialsFailure('Bad password entered');
      expect(
        failure.toString(),
        equals('InvalidCredentialsFailure: Bad password entered'),
      );
    });
  });
}
