# Siyar Al-Sahaba (سِيَرُ الصَّحَابَة رضي الله عنهم)

A heritage-inspired, offline-first digital compendium and interactive children's learning platform dedicated to the biographies of the Companions of Prophet Muhammad (ﷺ). Built with Flutter and Firebase, the application presents classical scholarly narratives through an Andalusian manuscript aesthetic, paired with an interactive Kids Learning ("تعلم الأطفال") module and a role-guarded administrative dashboard.

---

## Overview

**Siyar Al-Sahaba** bridges classical Islamic historiography with modern multiplatform engineering. The platform delivers verified Sahaba biographies structured into classical cohorts with documented primary citations, an Andalusian manuscript reading experience, offline-first local caching and synchronization, an interactive children's video & quiz platform, and an administrative content management system.

---

## Main Application Features

### Historical Content & Discovery
- **Classical Cohorts:** Biographies organized across traditional cohorts (الخلفاء الراشدون، المهاجرون الأولون، الأنصار، القادة والفرسان، العلماء والفقهاء، أمهات المؤمنين والصحابيات).
- **Documented Bibliography:** Inline citations mapped to classical biographical works.
- **Chronological Timeline & Wisdom:** Milestone timeline, prophetic traditions, and curated reflections.
- **In-Memory Arabic Search:** Fast client-side search across companion names, honorifics, and narratives.
- **Manuscript Reader Mode:** Classical Arabic typography (*Amiri*, *Aref Ruqaa*, *Amiri Quran*), full Right-to-Left (RTL) layout and directional icons, reading progress tracking, and bookmarks.

### Offline-First Architecture
- **Local Persistence:** Local caching via Isar Database on native platforms.
- **Background Sync Engine:** Bidirectional synchronization queue for reading progress, bookmarks, and quiz completions.
- **Monotonic Guarantees:** Progress invariants (`isCompleted = true` and monotonic `bestScore`) ensure completed work is never overwritten.

### Kids Learning Experience ("تعلم الأطفال")
- **Compact Main Screen:**
  - Displays at most **2 featured educational categories** on the main Kids Learning screen (`LearningHomeScreen`), keeping the landing view clean and scannable.
  - Displays a maximum of **3 videos per educational category/section** on the main screen.
  - Sections with more than 3 videos display a clear **"عرض الكل" (View All)** button linking directly to that category; sections with 3 or fewer videos omit unnecessary View All links.
- **Dedicated View All & Category Filtering (`/learning/lessons`):**
  - `LearningAllLessonsScreen` allows browsing all published educational videos in a responsive grid.
  - Horizontal RTL filter chips support filtering by any active educational category (with lesson counts) or returning to **"الكل" (All)**.
- **Interactive Quizzes & Offline Error Handling:**
  - Video-gated 10-question evaluation quizzes graded server-side via Cloud Functions (`submitQuizAnswers`).
  - When offline or encountering network/platform runtime errors (such as `java.util.concurrent.ExecutionException`, `SocketException`, or `UNAVAILABLE`), raw technical exceptions are intercepted and replaced with a friendly Arabic message:
    > **"يحتاج الاختبار إلى اتصال بالإنترنت. من فضلك اتصل بالإنترنت وحاول مرة أخرى."**
  - Includes an **"إعادة المحاولة" (Retry)** action while preserving the child's current answers.

### Gamification, Auth & Admin Dashboard
- **Achievements:** Deterministic achievement evaluation and monotonic badge unlocking.
- **Authentication:** Anonymous Firebase Auth for immediate guest progress, plus Google Sign-In and Email/Password linking.
- **Admin Dashboard (`/admin`):** Role-guarded via Firebase Custom Claims (`admin: true`) for managing biographies, categories, timeline, references, quotes, and Kids Learning content, with append-only audit logging.

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Framework** | [Flutter](https://flutter.dev/) (`3.47.1` stable) |
| **Language** | [Dart](https://dart.dev/) (`^3.13.1`) |
| **State Management** | [Flutter Riverpod](https://riverpod.dev/) (`^3.4.3`) |
| **Routing** | [GoRouter](https://pub.dev/packages/go_router) (`^18.0.1`) |
| **Local Database** | [Isar Database](https://isar.dev/) (`3.1.0+1`) |
| **Backend & Cloud** | [Firebase](https://firebase.google.com/) (Auth, Cloud Firestore, Storage, Cloud Functions, Analytics, Crashlytics, App Check) |
| **Cloud Functions** | TypeScript / Node.js (`functions/`) |
| **Video Playback** | `youtube_player_iframe` (`^6.0.2`) |

---

## Architecture

The codebase follows a **Clean Layered Architecture** with feature-first modularization:

```text
lib/
├── core/                        # Shared infrastructure (config, firebase, router, sync, theme, utils, widgets)
├── firebase_options.dart        # Generated FlutterFire client options
├── main.dart                    # Application entrypoint and service initialization
└── features/                    # Modular feature domains (domain / data / presentation)
    ├── achievements/            # Achievement definitions, evaluators, and UI
    ├── admin/                   # Role-guarded admin dashboard and editors
    ├── auth/                    # Firebase Auth, Google Sign-In, and account linking
    ├── bookmarks/               # Saved biographies and bookmark state
    ├── categories/              # Cohort classifications and category views
    ├── content/                 # Timeline, wisdom, quotes, and references screens
    ├── explore/                 # Discovery and exploration view
    ├── home/                    # Landing screen and featured sections
    ├── learning/                # Kids Learning lessons, View All browser, and quiz session/UI
    ├── navigation/              # Adaptive navigation shell (mobile/desktop)
    ├── onboarding/              # First-launch onboarding flow
    ├── progress/                # Reading progress tracking and persistence
    ├── quotes/                  # Prophetic sayings data/domain models
    ├── references/              # Classical bibliography data/domain models
    ├── stories/                 # Sahaba biographies and manuscript reader
    ├── timeline/                # Chronological milestone data/domain models
    └── wisdom/                  # Reflections data/domain models
```

Each feature separates concerns into:
- **`domain/`**: Pure Dart entities and repository interfaces.
- **`data/`**: DTOs, Isar mappers, and Firestore/local repository implementations.
- **`presentation/`**: Riverpod providers/controllers, screens, and widgets.

---

## Repository Structure

```text
Siyar_Application/
├── android/                     # Android native project and Gradle Kotlin DSL configuration
├── assets/                      # Fonts (Amiri, Aref Ruqaa, Amiri Quran) and image assets
├── docs/                        # Architecture, schema, security, and setup documentation
├── functions/                   # Firebase Cloud Functions (TypeScript)
├── ios/                         # iOS native project and Xcode workspace
├── lib/                         # Flutter application source code
├── migration/                   # Historical JSON fixtures
├── scripts/                     # Utility and maintenance scripts
├── test/                        # Unit, widget, sync, security, and responsive test suites
├── web/                         # Web platform entrypoint and manifest
├── analysis_options.yaml        # Dart/Flutter lint configuration
├── firebase.json                # Firebase CLI configuration
├── firestore.rules              # Cloud Firestore security rules
├── firestore.indexes.json       # Firestore composite indexes
├── storage.rules                # Firebase Storage security rules
├── pubspec.yaml                 # Flutter dependencies manifest
├── pubspec.lock                 # Locked dependency versions
└── README.md                    # Project documentation
```

---

## Setup & Installation

### Prerequisites
- **Flutter SDK:** `3.47.1` (stable channel)
- **Dart SDK:** `3.13.1`
- **Node.js & npm:** For `functions/` (Cloud Functions)
- **Android Studio / Android SDK:** For Android builds (Java 17)

### Install Dependencies
```bash
# 1. Clone the repository
git clone https://github.com/NaghaamReda/Siyar_Application.git
cd Siyar_Application

# 2. Install Flutter dependencies (preserving pubspec.lock)
flutter pub get

# 3. (Optional) Install Cloud Functions dependencies if working on backend functions
npm --prefix functions install
```

---

## Running the Application

```bash
# Run on Android device or emulator (debug mode defaults to development environment)
flutter run -d android

# Run on Chrome (Web)
flutter run -d chrome

# Connect explicitly to production or development environment via dart-define
flutter run -d android --dart-define=ENVIRONMENT=development
flutter run -d android --dart-define=ENVIRONMENT=production
```

> **Note on Debug vs. Release Behavior:** In `lib/core/config/app_environment.dart`, `AppConfig.fromEnvironment()` defaults to `development` (local Firebase emulators) in debug/profile builds unless `--dart-define=ENVIRONMENT=production` is passed, and defaults to `production` in release builds (`kReleaseMode`).

---

## Testing & Static Analysis

```bash
# Run static analysis
flutter analyze

# Run the complete Flutter test suite
flutter test

# Run Kids Learning tests specifically
flutter test test/features/learning/

# Check formatting
dart format --output=none --set-exit-if-changed .
```

---

## Firebase Setup Requirements

Client configuration files required by the app (`firebase.json`, `.firebaserc`, `android/app/google-services.json`, `lib/firebase_options.dart`) are included without private server credentials or signing keys.

To run or build for your own Firebase environment:
1. Enable **Anonymous**, **Email/Password**, and **Google** authentication providers in Firebase Console.
2. Register your Android signing SHA-1/SHA-256 fingerprints in Firebase Console for Google Sign-In to succeed on physical devices.
3. For Android release signing, provide your local `android/key.properties` and keystore file locally (excluded from Git via `.gitignore`; never commit signing credentials).

---

## Current Project Status & Known Limitations

- **Verified Baseline (Previously Reported):**
  - `flutter analyze`: 0 issues found.
  - Full test suite: 606/606 tests passing.
  - Release APK (`67.98 MB`) verified on a physical Android device for Google Sign-In, Firebase data loading, Kids Learning UI limits/filtering, and offline quiz error handling.
- **Known Limitations:**
  - Release signing credentials (`android/key.properties` and `*.jks` keystores) are intentionally omitted from version control and must be supplied locally when building signed release APKs/AABs.
  - Debug builds default to local Firebase emulators (`localhost`) unless `--dart-define=ENVIRONMENT=production` is specified.
