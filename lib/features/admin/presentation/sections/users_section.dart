import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';

import '../admin_providers.dart';

/// Privileged user account lookup section.
/// Queries Firebase Auth strictly via the trusted Cloud Function endpoint.
/// Never exposes raw tokens, credentials, or passwords.
class UsersSection extends ConsumerStatefulWidget {
  const UsersSection({super.key});

  @override
  ConsumerState<UsersSection> createState() => _UsersSectionState();
}

class _UsersSectionState extends ConsumerState<UsersSection> {
  final _queryController = TextEditingController();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lookupState = ref.watch(adminUserLookupProvider);
    final isNarrow = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 16 : 24,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الاستعلام عن الحسابات والمستخدمين',
                style: TextStyle(
                  fontSize: isNarrow ? 20 : 24,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'استعلام سيادي موثق عبر Cloud Function مشفرة للبحث بالبريد الإلكتروني أو معرّف UID',
                style: TextStyle(fontSize: 14, color: context.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Search Box
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: isNarrow ? double.infinity : 400,
                  child: TextField(
                    controller: _queryController,
                    decoration: InputDecoration(
                      hintText:
                          'أدخل البريد الإلكتروني للمستخدم أو معرّف UID...',
                      prefixIcon: Icon(
                        Icons.person_search,
                        color: context.primaryAccent,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: context.borderColor),
                      ),
                      filled: true,
                      fillColor: context.surfaceColor,
                    ),
                    onSubmitted: (val) => _handleLookup(),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.goldColor,
                    foregroundColor: const Color(0xFF2E2012),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                  ),
                  onPressed: _handleLookup,
                  icon: const Icon(Icons.search, size: 20),
                  label: const Text(
                    'استعلام',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Results / Feedback
          lookupState.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF96442E).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF96442E)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFF96442E)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'خطأ أثناء الاستعلام: $err',
                      style: const TextStyle(
                        color: Color(0xFF96442E),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            data: (user) {
              if (user == null) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 48,
                        color: context.goldColor,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'أدخل بريداً أو UID صالحاً للاستعلام عن تفاصيل الحساب.',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ملاحظة أمنية: لا يتم إظهار أي كلمات مرور أو رموز تحقق حساسة إطلاقاً.',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: context.goldColor,
                          child: const Icon(Icons.person, color: Colors.white),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user['displayName'] ??
                                  user['email'] ??
                                  user['uid'],
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                            Text(
                              'معرّف UID: ${user['uid']}',
                              style: TextStyle(
                                fontSize: 12,
                                fontFamily: 'monospace',
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Divider(height: 32, color: context.borderColor),
                    Wrap(
                      spacing: 32,
                      runSpacing: 16,
                      children: [
                        _buildInfoTile(
                          context,
                          'البريد الإلكتروني',
                          user['email'] ?? 'غير مسجل (حساب ضيف)',
                        ),
                        _buildInfoTile(
                          context,
                          'حالة توثيق البريد',
                          user['emailVerified'] == true
                              ? 'موثق ✓'
                              : 'غير موثق ✗',
                        ),
                        _buildInfoTile(
                          context,
                          'تاريخ إنشاء الحساب',
                          user['creationTime'] ?? 'غير متاح',
                        ),
                        _buildInfoTile(
                          context,
                          'آخر تسجيل دخول',
                          user['lastSignInTime'] ?? 'غير متاح',
                        ),
                        _buildInfoTile(
                          context,
                          'حالة الحساب',
                          user['disabled'] == true ? 'معطل' : 'نشط',
                        ),
                        _buildInfoTile(
                          context,
                          'مزودو الخدمة (Providers)',
                          (user['providerIds'] as List?)?.join(' • ') ??
                              'لا يوجد',
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(BuildContext context, String title, String value) {
    return SizedBox(
      width: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: context.goldColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: context.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _handleLookup() {
    final q = _queryController.text.trim();
    if (q.isNotEmpty) {
      ref.read(adminUserLookupProvider.notifier).lookup(q);
    }
  }
}
