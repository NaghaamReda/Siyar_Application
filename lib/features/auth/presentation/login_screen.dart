import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/widgets/theme_toggle_button.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';

import '../domain/auth_failure.dart';
import 'auth_providers.dart';
import 'forgot_password_dialog.dart';

/// Authentication Screen providing Email, Google, and Guest access.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleEmailLogin() async {
    if (!_formKey.currentState!.validate()) return;
    ref.read(authControllerProvider.notifier).clearError();

    final success = await ref
        .read(authControllerProvider.notifier)
        .signInWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (success && mounted) {
      context.go('/');
    }
  }

  Future<void> _handleGoogleLogin() async {
    ref.read(authControllerProvider.notifier).clearError();
    final success = await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle();
    if (success && mounted) {
      context.go('/');
    }
  }

  Future<void> _handleGuestLogin() async {
    ref.read(authControllerProvider.notifier).clearError();
    final success = await ref
        .read(authControllerProvider.notifier)
        .signInAnonymously();
    if (success && mounted) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    // Extract user-friendly error message if present
    String? errorMessage;
    if (authState.hasError) {
      final err = authState.error;
      if (err is AuthFailure) {
        errorMessage = err.toArabicMessage();
      } else {
        errorMessage = 'حدث خطأ أثناء المصادقة؛ يرجى المحاولة لاحقًا.';
      }
    }

    return SafeBackScope(
      fallbackRoute: '/',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: const AppBackButton(
            fallbackRoute: '/',
            tooltip: 'العودة للرئيسية',
          ),
          actions: const [
            ThemeToggleButton(),
          ],
        ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Heading Emblem & Title
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              'assets/images/logo.png',
                              width: 88,
                              height: 88,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '۞',
                            style: TextStyle(
                              fontSize: 20,
                              color: Color(0xFFB08A3E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'سِيَرُ الصَّحَابَة',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                        fontFamily: 'Aref Ruqaa',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'تسجيل الدخول لمزامنة تقدم القراءة والمفضلة',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: context.textSecondary),
                    ),
                    const SizedBox(height: 24),

                    // Error Notification Banner
                    if (errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF96442E)
                              .withValues(alpha: 0.12),
                          border: Border.all(color: const Color(0xFF96442E)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Color(0xFF96442E),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage,
                                style: const TextStyle(
                                  color: Color(0xFF96442E),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Email Field
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(color: context.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'البريد الإلكتروني',
                        labelStyle: TextStyle(color: context.textSecondary),
                        prefixIcon: Icon(
                          Icons.email_outlined,
                          color: context.goldColor,
                        ),
                        filled: true,
                        fillColor: context.surfaceSecondary,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: context.borderColor,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: context.borderSubtle,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: context.goldColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'يرجى إدخال البريد الإلكتروني';
                        }
                        if (!val.contains('@') || !val.contains('.')) {
                          return 'صيغة البريد الإلكتروني غير صالحة';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: TextStyle(color: context.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        labelStyle: TextStyle(color: context.textSecondary),
                        prefixIcon: Icon(
                          Icons.lock_outline,
                          color: context.goldColor,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: context.textSecondary,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                        filled: true,
                        fillColor: context.surfaceSecondary,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: context.borderColor,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: context.borderSubtle,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: context.goldColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'يرجى إدخال كلمة المرور';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),

                    // Forgot Password
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: () => showDialog(
                           context: context,
                          builder: (ctx) => const ForgotPasswordDialog(),
                        ),
                        child: Text(
                          'نسيت كلمة المرور؟',
                          style: TextStyle(
                            color: context.primaryAccent,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Submit Email Login Button
                    ElevatedButton(
                      onPressed: isLoading ? null : _handleEmailLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.goldColor,
                        foregroundColor: context.isDarkMode ? AppColors.darkMidnightNavy : const Color(0xFF241708),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.isDarkMode ? AppColors.darkMidnightNavy : const Color(0xFF241708),
                              ),
                            )
                          : const Text(
                              'تسجيل الدخول',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),

                    // Google Sign-In Button
                    OutlinedButton.icon(
                      onPressed: isLoading ? null : _handleGoogleLogin,
                      icon: Icon(
                        Icons.account_circle,
                        color: context.textPrimary,
                      ),
                      label: Text(
                        'الدخول بواسطة حساب Google',
                        style: TextStyle(
                          color: context.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: context.goldColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Guest / Anonymous Button
                    TextButton(
                      onPressed: isLoading ? null : _handleGuestLogin,
                      child: Text(
                        'المتابعة كزائر (بدون حساب)',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 14,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Registration Link
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'ليس لديك حساب بعد؟',
                          style: TextStyle(color: context.textSecondary),
                        ),
                        TextButton(
                          onPressed: () => context.push('/auth/register'),
                          child: Text(
                            'إنشاء حساب جديد',
                            style: TextStyle(
                              color: context.goldColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
