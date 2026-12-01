import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import 'auth_providers.dart';

/// Dialog allowing users to request a password reset email in Arabic.
class ForgotPasswordDialog extends ConsumerStatefulWidget {
  const ForgotPasswordDialog({super.key});

  @override
  ConsumerState<ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<ForgotPasswordDialog> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _sentSuccess = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final success = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordResetEmail(_emailController.text);

    if (mounted) {
      setState(() {
        _isLoading = false;
        _sentSuccess = success;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: context.goldColor),
      ),
      title: Text(
        'استعادة كلمة المرور',
        style: TextStyle(color: context.textPrimary, fontWeight: FontWeight.bold),
      ),
      content: _sentSuccess
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: context.goldColor,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  'تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني بنجاح. يرجى التحقق من صندوق الوارد.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.textPrimary, fontSize: 14),
                ),
              ],
            )
          : Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'أدخل بريدك الإلكتروني المسجل لإرسال رابط تعيين كلمة المرور الجديدة:',
                    style: TextStyle(color: context.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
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
                        borderSide: BorderSide(color: context.borderSubtle),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: context.borderSubtle),
                      ),
                    ),
                    validator: (val) => val == null || !val.contains('@')
                        ? 'يرجى إدخال بريد صالح'
                        : null,
                  ),
                ],
              ),
            ),
      actions: [
        if (_sentSuccess)
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.goldColor,
              foregroundColor: context.isDark ? AppColors.darkMidnightNavy : const Color(0xFF241708),
            ),
            child: const Text('تم'),
          )
        else ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'إلغاء',
              style: TextStyle(color: context.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : _handleReset,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.goldColor,
              foregroundColor: context.isDark ? AppColors.darkMidnightNavy : const Color(0xFF241708),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'إرسال الرابط',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ],
    );
  }
}
