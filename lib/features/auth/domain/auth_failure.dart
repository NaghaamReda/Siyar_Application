/// Base failure class for authentication operations.
sealed class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);

  /// Returns a user-friendly, safe Arabic message suitable for UI display.
  String toArabicMessage();

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when the email or password provided is incorrect or the user does not exist.
class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure([
    super.message = 'Invalid credentials provided.',
  ]);

  @override
  String toArabicMessage() => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
}

/// Thrown when attempting to register an email that already belongs to an existing account.
class EmailAlreadyInUseFailure extends AuthFailure {
  const EmailAlreadyInUseFailure([super.message = 'Email already in use.']);

  @override
  String toArabicMessage() => 'البريد الإلكتروني مستخدم بالفعل في حساب آخر.';
}

/// Thrown when a password does not meet minimum strength requirements.
class WeakPasswordFailure extends AuthFailure {
  const WeakPasswordFailure([
    super.message = 'The password provided is too weak.',
  ]);

  @override
  String toArabicMessage() =>
      'كلمة المرور ضعيفة جدًا؛ يرجى اختيار كلمة مرور أطول وأقوى.';
}

/// Thrown when attempting to link a guest account with a credential that is already
/// associated with a different Firebase account.
class CredentialAlreadyLinkedFailure extends AuthFailure {
  const CredentialAlreadyLinkedFailure([
    super.message = 'This credential is already linked to another account.',
  ]);

  @override
  String toArabicMessage() =>
      'بيانات تسجيل الدخول هذه مرتبطة بالفعل بحساب آخر. يرجى تسجيل الدخول مباشرة لحسابك القديم أو استخدام حساب مختلف لترقية هذا الحساب الضيف.';
}

/// Thrown when the user cancels an interactive OAuth flow (e.g. Google Sign-In prompt).
class AuthCancelledFailure extends AuthFailure {
  const AuthCancelledFailure([
    super.message = 'Authentication was cancelled by user.',
  ]);

  @override
  String toArabicMessage() => 'تم إلغاء عملية تسجيل الدخول.';
}

/// Thrown when network connectivity is lost or timed out during authentication.
class AuthNetworkFailure extends AuthFailure {
  const AuthNetworkFailure([super.message = 'Network connectivity failure.']);

  @override
  String toArabicMessage() =>
      'تعذر الاتصال بالشبكة؛ يرجى التحقق من اتصالك بالإنترنت والمحاولة مجددًا.';
}

/// Thrown when a user account has been disabled or suspended.
class UserDisabledFailure extends AuthFailure {
  const UserDisabledFailure([
    super.message = 'User account has been disabled.',
  ]);

  @override
  String toArabicMessage() => 'تم تعطيل هذا الحساب. يرجى مراجعة إدارة التطبيق.';
}

/// Thrown when an unmapped or server-side error occurs.
class ServerAuthFailure extends AuthFailure {
  const ServerAuthFailure([
    super.message = 'A server error occurred during authentication.',
  ]);

  @override
  String toArabicMessage() =>
      'حدث خطأ في خادم المصادقة؛ يرجى المحاولة مرة أخرى لاحقًا.';
}
