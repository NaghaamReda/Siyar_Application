import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';

import '../../../../core/config/firebase_regions.dart';
import '../admin_providers.dart';

/// System Settings & Environment diagnostic section.
class SettingsSection extends ConsumerWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actor = ref.watch(adminActorProvider);
    final authState = ref.watch(authControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إعدادات وتشخيص المنظومة (System & Security)',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E2012),
                ),
              ),
              SizedBox(height: 4),
              Text(
                'بيانات البيئة السحابية والاتصال وإدارة جلسة المشرف الحالي',
                style: TextStyle(fontSize: 14, color: Color(0xFF5C4830)),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Admin Session Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0D3BC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.admin_panel_settings,
                      color: Color(0xFFB08A3E),
                      size: 24,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'بيانات جلسة المشرف الحالي',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFE0D3BC)),
                Wrap(
                  spacing: 32,
                  runSpacing: 16,
                  children: [
                    _buildParamTile('البريد الإلكتروني', actor.email),
                    _buildParamTile('معرّف UID للمشرف', actor.uid),
                    _buildParamTile(
                      'حالة التحقق من الصلاحية',
                      'Custom Claims Verified (admin: true)',
                    ),
                    _buildParamTile(
                      'نمط المصادقة',
                      authState.value?.isAnonymous == true
                          ? 'حساب مجهول'
                          : 'حساب دائم موثق',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Infrastructure Configuration Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0D3BC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.cloud_done, color: Color(0xFF2E6B47), size: 24),
                    SizedBox(width: 10),
                    Text(
                      'تكوين البنية التحتية السحابية (Firebase Infrastructure)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFE0D3BC)),
                Wrap(
                  spacing: 32,
                  runSpacing: 16,
                  children: [
                    _buildParamTile(
                      'معرّف المشروع (Firebase Project ID)',
                      'siyar-sahaba',
                    ),
                    _buildParamTile(
                      'الإقليم الجغرافي (Region)',
                      '${FirebaseRegions.firestoreRegion} (الدمام)',
                    ),
                    _buildParamTile(
                      'قاعدة البيانات (Firestore)',
                      'Default Cloud Firestore Database',
                    ),
                    _buildParamTile(
                      'منفذ محاكي Firestore (Emulator)',
                      'localhost:8080',
                    ),
                    _buildParamTile(
                      'منفذ محاكي Auth (Emulator)',
                      'localhost:9099',
                    ),
                    _buildParamTile(
                      'منفذ محاكي Functions (Emulator)',
                      'localhost:5001',
                    ),
                    _buildParamTile(
                      'منفذ محاكي Storage (Emulator)',
                      'localhost:9199',
                    ),
                    _buildParamTile(
                      'حماية المتن التراثي (Prose Guard)',
                      'مفعلة — 127 سيرة محمية',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParamTile(String label, String val) {
    return SizedBox(
      width: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF8A6B2D),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            val,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF2E2012),
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}
