import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/auth_failure.dart';
import 'auth_providers.dart';

/// Modal dialog allowing an anonymous guest to link their account to Google or Email,
/// preserving their active UID and reading progress.
class AccountLinkingDialog extends ConsumerStatefulWidget {
  const AccountLinkingDialog({super.key});

  @override
  ConsumerState<AccountLinkingDialog> createState() =>
      _AccountLinkingDialogState();
}

class _AccountLinkingDialogState extends ConsumerState<AccountLinkingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showEmailFields = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleLink() async {
    ref.read(authControllerProvider.notifier).clearError();
    final success = await ref
        .read(authControllerProvider.notifier)
        .linkWithGoogle();
    if (success && mounted) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تمت ترقية الحساب بنجاح، وحفظ كامل تقدمك ومفضلتك!'),
          backgroundColor: Color(0xFFB08A3E),
        ),
      );
    }
  }

  Future<void> _handleEmailLink() async {
    if (!_formKey.currentState!.validate()) return;
    ref.read(authControllerProvider.notifier).clearError();

    final success = await ref
        .read(authControllerProvider.notifier)
        .linkWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (success && mounted) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم ربط الحساب بنجاح، وحفظ كامل تقدمك ومفضلتك!'),
          backgroundColor: Color(0xFFB08A3E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    String? errorMessage;
    if (authState.hasError) {
      final err = authState.error;
      if (err is AuthFailure) {
        errorMessage = err.toArabicMessage();
      } else {
        errorMessage = 'تعذر ربط الحساب؛ يرجى المحاولة لاحقًا.';
      }
    }

    return AlertDialog(
      backgroundColor: context.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: context.goldColor),
      ),
      title: Row(
        children: [
          Icon(Icons.shield_outlined, color: context.goldColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'ترقية الحساب وحفظ التقدم',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'أنت مسجل حاليًا كـ «زائر». لضمان عدم ضياع تقدمك في القراءة وقائمة المفضلة عند تغيير الجهاز أو حذف التطبيق، يمكنك ربط حسابك الدائم دون أن تفقد أي بيانات.',
                style: TextStyle(
                  fontSize: 14,
                  color: context.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),

              if (errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.primaryAccent.withValues(alpha: 0.12),
                    border: Border.all(color: context.primaryAccent),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    errorMessage,
                    style: TextStyle(
                      color: context.primaryAccent,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Link with Google Button
              OutlinedButton.icon(
                onPressed: isLoading ? null : _handleGoogleLink,
                icon: Icon(
                  Icons.account_circle,
                  color: context.textPrimary,
                ),
                label: Text(
                  'ربط بواسطة حساب Google',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: context.goldColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Toggle Email Link Form
              if (!_showEmailFields) ...[
                TextButton(
                  onPressed: () => setState(() => _showEmailFields = true),
                  child: Text(
                    'أو الربط بواسطة البريد الإلكتروني وكلمة المرور',
                    style: TextStyle(color: context.textSecondary, fontSize: 13),
                  ),
                ),
              ] else ...[
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Divider(color: context.goldColor, height: 24),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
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
                            borderSide: BorderSide(color: context.borderSubtle),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: context.borderSubtle),
                          ),
                        ),
                        validator: (val) => val == null || !val.contains('@')
                            ? 'بريد إلكتروني غير صالح'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                        style: TextStyle(color: context.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور الجديدة',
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
                              color: context.textMuted,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                          filled: true,
                          fillColor: context.surfaceSecondary,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: context.borderSubtle),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: context.borderSubtle),
                          ),
                        ),
                        validator: (val) => val == null || val.length < 6
                            ? 'كلمة المرور ٦ أحرف على الأقل'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: isLoading ? null : _handleEmailLink,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.goldColor,
                          foregroundColor: context.isDark
                              ? AppColors.darkMidnightNavy
                              : const Color(0xFF241708),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 24,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'تأكيد ترقية الحساب',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            'إلغاء',
            style: TextStyle(color: context.textSecondary),
          ),
        ),
      ],
    );
  }
}
