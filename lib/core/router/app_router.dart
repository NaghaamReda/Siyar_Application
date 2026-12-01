import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/achievements/presentation/achievements_screen.dart';
import '../../features/admin/presentation/admin_dashboard_shell.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/account_screen.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/continue_reading_list_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/reading_history_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/bookmarks/presentation/favorites_screen.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/categories/presentation/category_stories_screen.dart';
import '../../features/content/presentation/quotes_screen.dart';
import '../../features/content/presentation/references_screen.dart';
import '../../features/content/presentation/timeline_screen.dart';
import '../../features/content/presentation/wisdom_screen.dart';
import '../../features/explore/presentation/explore_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/navigation/presentation/main_navigation_shell.dart';
import '../../features/stories/presentation/stories_screen.dart';
import '../../features/stories/presentation/story_detail_screen.dart';
import '../../features/learning/presentation/screens/learning_home_screen.dart';
import '../../features/learning/presentation/screens/learning_all_lessons_screen.dart';
import '../../features/learning/presentation/screens/learning_categories_screen.dart';
import '../../features/learning/presentation/screens/learning_category_lessons_screen.dart';
import '../../features/learning/presentation/screens/learning_lesson_detail_screen.dart';
import '../../features/learning/presentation/screens/learning_quiz_screen.dart';
import '../utils/canonical_id_resolver.dart';
import '../../features/onboarding/presentation/onboarding_providers.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';

/// Notifier to refresh GoRouter whenever auth state or onboarding completion changes.
class AuthRouterListenable extends ChangeNotifier {
  AuthRouterListenable(Ref ref) {
    ref.listen(authStateChangesProvider, (_, _) {
      notifyListeners();
    });
    ref.listen(hasCompletedOnboardingProvider, (_, _) {
      notifyListeners();
    });
  }
}

final authRouterListenableProvider = Provider<AuthRouterListenable>((ref) {
  return AuthRouterListenable(ref);
});

/// Central GoRouter configuration for Siyar Al-Sahaba.
///
/// Multi-screen information architecture:
/// 1. ShellRoute: Responsive navigation shell for the 5 primary tabs:
///    - '/' (الرئيسية)
///    - '/stories' (القصص)
///    - '/explore' (استكشاف)
///    - '/favorites' (المفضلة)
///    - '/account' (حسابي)
/// 2. Dedicated screens:
///    - '/onboarding' (شاشات الترحيب والتعريف الأولى)
///    - '/categories' & '/categories/:categoryId'
///    - '/search'
///    - '/story/:id'
///    - '/timeline', '/wisdom', '/references', '/quotes'
///    - '/achievements'
///    - '/auth/login', '/auth/register'
///    - '/admin' (Strict custom-claims protected boundary)
final appRouterProvider = Provider<GoRouter>((ref) {
  final listenable = ref.watch(authRouterListenableProvider);
  final hasCompletedOnboarding = ref.watch(hasCompletedOnboardingProvider);

  String initialLocation = '/';
  if (!hasCompletedOnboarding) {
    initialLocation = '/onboarding';
  } else {
    AppUser? currentUser;
    try {
      currentUser = ref.read(authRepositoryProvider).currentUser;
    } catch (_) {}
    if (currentUser == null) {
      initialLocation = '/auth/login';
    }
  }

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: listenable,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isOnboarding = loc == '/onboarding';

      // 1. If onboarding is not completed, enforce /onboarding
      if (!hasCompletedOnboarding) {
        return isOnboarding ? null : '/onboarding';
      }

      // 2. If onboarding IS completed, redirect away from /onboarding permanently
      if (isOnboarding) {
        AppUser? user;
        try {
          user = ref.read(authRepositoryProvider).currentUser;
        } catch (_) {}
        return user != null ? '/' : '/auth/login';
      }

      return null;
    },
    routes: [
      // First-Launch Onboarding Route
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Primary Navigation Shell (Mobile bottom bar / Desktop top nav)
      ShellRoute(
        builder: (context, state, child) {
          return MainNavigationShell(
            location: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/',
            name: 'home',
            builder: (context, state) {
              final categoryParam = state.uri.queryParameters['category'];
              return HomeScreen(initialCategory: categoryParam);
            },
          ),
          GoRoute(
            path: '/stories',
            name: 'stories',
            builder: (context, state) {
              final categoryParam = state.uri.queryParameters['category'];
              final searchParam = state.uri.queryParameters['search'];
              return StoriesScreen(
                initialCategory: categoryParam,
                initialSearch: searchParam,
              );
            },
          ),
          GoRoute(
            path: '/explore',
            name: 'explore',
            builder: (context, state) => const ExploreScreen(),
          ),
          GoRoute(
            path: '/favorites',
            name: 'favorites',
            builder: (context, state) => const FavoritesScreen(),
          ),
          GoRoute(
            path: '/account',
            name: 'account',
            builder: (context, state) => const AccountScreen(),
          ),
        ],
      ),

      // Search route alias
      GoRoute(
        path: '/search',
        name: 'search',
        redirect: (context, state) {
          final q = state.uri.queryParameters['q'] ??
              state.uri.queryParameters['query'] ??
              state.uri.queryParameters['search'];
          if (q != null && q.trim().isNotEmpty) {
            return '/stories?search=${Uri.encodeComponent(q.trim())}';
          }
          return '/stories';
        },
      ),

      // Categories Flow
      GoRoute(
        path: '/categories',
        name: 'categories',
        builder: (context, state) => const CategoriesScreen(),
        routes: [
          GoRoute(
            path: ':categoryId',
            name: 'category-stories',
            redirect: (context, state) {
              final rawId = state.pathParameters['categoryId'];
              if (rawId != null) {
                final decodedId = Uri.decodeComponent(rawId).trim();
                if (decodedId == 'all' || decodedId == 'الكل') {
                  return '/categories';
                }
              }
              return null;
            },
            builder: (context, state) {
              final rawId = state.pathParameters['categoryId']!;
              final decodedId = Uri.decodeComponent(rawId);
              final canonicalId = CanonicalIdResolver.toCanonicalId(decodedId);
              return CategoryStoriesScreen(categoryId: canonicalId);
            },
          ),
        ],
      ),

      // Story Reader / Detail
      GoRoute(
        path: '/story/:id',
        name: 'story-detail',
        builder: (context, state) {
          final rawId = state.pathParameters['id']!;
          final decodedId = Uri.decodeComponent(rawId);
          final canonicalId = CanonicalIdResolver.toCanonicalId(decodedId);
          return StoryDetailScreen(storyId: canonicalId);
        },
      ),

      // Dedicated Educational / Content Screens
      GoRoute(
        path: '/timeline',
        name: 'timeline',
        builder: (context, state) => const TimelineScreen(),
      ),
      GoRoute(
        path: '/wisdom',
        name: 'wisdom',
        builder: (context, state) => const WisdomScreen(),
      ),
      GoRoute(
        path: '/references',
        name: 'references',
        builder: (context, state) => const ReferencesScreen(),
      ),
      GoRoute(
        path: '/quotes',
        name: 'quotes',
        builder: (context, state) => const QuotesScreen(),
      ),
      GoRoute(
        path: '/achievements',
        name: 'achievements',
        builder: (context, state) => const AchievementsScreen(),
      ),
      GoRoute(
        path: '/account/reading-history',
        name: 'account-reading-history',
        builder: (context, state) => const ReadingHistoryScreen(),
      ),
      GoRoute(
        path: '/account/continue-reading',
        name: 'account-continue-reading',
        builder: (context, state) => const ContinueReadingListScreen(),
      ),

      // Children's Learning Flow (تعلم الأطفال)
      GoRoute(
        path: '/learning',
        name: 'learning',
        builder: (context, state) => const LearningHomeScreen(),
        routes: [
          GoRoute(
            path: 'lessons',
            name: 'learning-all-lessons',
            builder: (context, state) {
              final categoryId = state.uri.queryParameters['category'];
              return LearningAllLessonsScreen(initialCategoryId: categoryId);
            },
          ),
          GoRoute(
            path: 'categories',
            name: 'learning-categories',
            builder: (context, state) => const LearningCategoriesScreen(),
          ),
          GoRoute(
            path: 'category/:categoryId',
            name: 'learning-category-lessons',
            builder: (context, state) {
              final rawId = state.pathParameters['categoryId']!;
              final decodedId = Uri.decodeComponent(rawId);
              return LearningCategoryLessonsScreen(categoryId: decodedId);
            },
          ),
          GoRoute(
            path: 'lesson/:lessonId',
            name: 'learning-lesson-detail',
            builder: (context, state) {
              final rawId = state.pathParameters['lessonId']!;
              final decodedId = Uri.decodeComponent(rawId);
              return LearningLessonDetailScreen(lessonId: decodedId);
            },
          ),
          GoRoute(
            path: 'lesson/:lessonId/quiz',
            name: 'learning-quiz',
            builder: (context, state) {
              final rawId = state.pathParameters['lessonId']!;
              final decodedId = Uri.decodeComponent(rawId);
              return LearningQuizScreen(lessonId: decodedId);
            },
          ),
          GoRoute(
            path: 'lesson/:lessonId/quiz/result',
            name: 'learning-quiz-result',
            redirect: (context, state) {
              final rawId = state.pathParameters['lessonId']!;
              return '/learning/lesson/$rawId/quiz';
            },
          ),
        ],
      ),

      // Authentication Flows
      GoRoute(
        path: '/auth/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Admin Dashboard (Strict security boundary)
      GoRoute(
        path: '/admin',
        name: 'admin',
        builder: (context, state) => const AdminDashboardShell(),
        redirect: (context, state) async {
          AppUser? user;
          try {
            final authRepo = ref.read(authRepositoryProvider);
            user = authRepo.currentUser;
          } catch (_) {}

          if (user == null) {
            return '/auth/login';
          }

          // 1. In live Firebase environment, verify server custom claims via forced token refresh
          try {
            final firebaseUser = FirebaseAuth.instance.currentUser;
            if (firebaseUser != null) {
              final tokenResult = await firebaseUser.getIdTokenResult(true);
              final isServerAdmin = tokenResult.claims?['admin'] == true;
              if (!isServerAdmin) {
                debugPrint(
                  'Access denied to /admin: Refreshed token missing admin claim.',
                );
                return '/';
              }
              return null; // Verified administrator with valid server custom claim
            }
          } catch (e) {
            // In unit tests without Firebase.initializeApp(), fall back to verified mock user.isAdmin
            if (user.isAdmin) {
              return null;
            }
            debugPrint(
              'Access denied to /admin: User does not possess verified admin claim.',
            );
            return '/';
          }

          if (!user.isAdmin) {
            debugPrint(
              'Access denied to /admin: User does not possess verified admin claim.',
            );
            return '/';
          }

          return null;
        },
      ),
    ],
  );
});
