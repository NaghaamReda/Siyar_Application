# Siyar Al-Sahaba — Target Architecture Specification

**Document Version**: 1.0.0  
**Phase**: 01 — Architecture & Technical Design  
**Status**: Ready for Human Approval  
**Author**: Antigravity  

---

## 1. System Topology & Context

The target Siyar Al-Sahaba platform is designed as an **offline-first, cloud-synchronized documentary application** preserving the classical Arabic manuscript identity while offering modern mobile performance, reading continuity, and authorized content governance.

```
                  +--------------------------------------------------+
                  |               Authorized Admin                   |
                  +--------------------------------------------------+
                                           |
                                           v
                       +---------------------------------------+
                       |   Flutter Web Admin Dashboard         |
                       +---------------------------------------+
                                           | (HTTPS / Firebase SDK)
                                           v
+-----------------------------------------------------------------------------------------+
|                                    FIREBASE BACKEND                                     |
|                                                                                         |
|  +---------------------+   +--------------------+   +--------------------------------+  |
|  | Firebase Auth       |   | Cloud Firestore    |   | Firebase Storage               |  |
|  | - Anonymous/Guest   |   | - Stories (127)    |   | - Audio Narrations             |  |
|  | - Google Sign-In    |   | - Categories (6)   |   | - Document Imagery             |  |
|  | - Email / Password  |   | - Timeline (14)    |   |                                |  |
|  | - Custom Claims     |   | - References (10)  |   +--------------------------------+  |
|  +---------------------+   | - Wisdom (3)       |   +--------------------------------+  |
|                            | - Quotes (3)       |   | Cloud Functions                |  |
|  +---------------------+   | - User Progress    |   | - Admin claim provisioning     |  |
|  | Firebase App Check  |   | - Achievements     |   | - Content integrity auditing   |  |
|  | - Play Integrity    |   | - Bookmarks        |   | - Daily aggregate rollups      |  |
|  | - App Attest        |   +--------------------+   +--------------------------------+  |
|  | - reCAPTCHA Ent.    |                                                                |
+-----------------------------------------------------------------------------------------+
                                           ^
                                           | (Secure HTTPS / Firestore Offline Cache)
                                           v
                       +---------------------------------------+
                       |        Flutter Mobile Client          |
                       |         (Android & iOS)               |
                       +---------------------------------------+
                         |                    |              |
                         v                    v              v
               +------------------+  +-----------------+  +-------------------+
               |  Isar / Drift    |  | Idempotent Sync |  | Local Asset Pack  |
               |  Offline DB SSOT |  | Execution Queue |  | Fonts & SVGs      |
               +------------------+  +-----------------+  +-------------------+
```

---

## 2. Flutter Application Architecture

### 2.1 Layered Feature-First Directory Layout

The codebase follows a strict **Feature-First Clean Architecture** layout. Each feature encapsulates its own presentation, domain, and data layers, preventing leakage across boundaries.

```
lib/
├── core/
│   ├── constants/            # App constants, Arabic string keys, asset paths
│   ├── errors/               # Typed AppFailure, Exception hierarchies, error mappings
│   ├── network/              # Connectivity monitoring, HTTP client interceptors
│   ├── router/               # GoRouter configuration, route names, auth/admin guards
│   ├── theme/                # Manuscript color tokens, typography scales, light/dark
│   └── utils/                # Arabic text normalizer, date formatters, text helpers
│
├── features/
│   ├── auth/                 # Anonymous auth, Google Sign-In, Email auth, account linking
│   │   ├── domain/           # AppUser, AuthFailure, UserRepository interface
│   │   ├── data/             # FirebaseAuthRepository, UserDto
│   │   └── presentation/     # AuthController, LoginSheet, AccountLinkingDialog
│   │
│   ├── stories/              # 127 Companion biographies, cards, filters, search
│   │   ├── domain/           # Story, Category, StoryFilter, StoryRepository interface
│   │   ├── data/             # StoryRepositoryImpl, StoryLocalSource, StoryRemoteSource
│   │   └── presentation/     # StoriesController, StoriesGrid, SearchBar, FilterChips
│   │
│   ├── reader/               # Detailed biography reader, drop-caps, expand sections
│   │   ├── domain/           # StorySection, StoryReference, ReaderSettings
│   │   ├── presentation/     # ReaderSheet, DropCapWord, CitationsList, ScrollTracker
│   │
│   ├── progress/             # Reading progress, history, stats, resume reading
│   │   ├── domain/           # ReadingProgress, ProgressSummary, ProgressRepository
│   │   ├── data/             # ProgressRepositoryImpl, LocalProgressStore
│   │   └── presentation/     # ProgressController, ProgressDashboard, ResumeCard
│   │
│   ├── achievements/         # Deterministic data-driven badges and milestones
│   │   ├── domain/           # Achievement, AchievementRule, AchievementEngine
│   │   ├── data/             # AchievementRepositoryImpl
│   │   └── presentation/     # AchievementsGrid, AchievementUnlockedDialog
│   │
│   ├── bookmarks/            # User bookmarked companions
│   │   ├── domain/           # Bookmark, BookmarkRepository
│   │   └── presentation/     # BookmarksList, BookmarkButton
│   │
│   ├── timeline/             # 14 Historical milestones (610 CE – 661 CE)
│   │   ├── domain/           # TimelineEvent, TimelineRepository
│   │   └── presentation/     # TimelineView, MilestoneNode
│   │
│   ├── wisdom/               # 3 Core lessons (الثبات، العدل والرحمة، طلب العلم والعمل)
│   │   ├── domain/           # WisdomArticle
│   │   └── presentation/     # WisdomCardsCarousel
│   │
│   ├── references/           # 10 Authoritative historical reference works
│   │   ├── domain/           # ReferenceWork
│   │   └── presentation/     # ReferencesGrid
│   │
│   └── admin/                # Admin Content Management (Mobile review & Web CRUD)
│       ├── domain/           # AdminStoryPayload, AuditLog, AdminRepository
│       ├── data/             # AdminRepositoryImpl
│       └── presentation/     # AdminDashboard, StoryEditorScreen, PublishDialog
│
├── data/
│   ├── local/                # Isar / Drift schema, migrations, database provider
│   ├── sync/                 # SyncQueue, SyncOperation, SyncCoordinator
│   └── firebase/             # Firestore, Storage, Functions client abstractions
│
├── app.dart                  # Root MaterialApp, Directionality(textDirection: RTL)
└── main.dart                 # App initialization, local DB warmup, crashlytics init
```

---

## 3. State Management & Dependency Injection

### 3.1 Riverpod Architecture
We utilize **Flutter Riverpod (2.x+)** with code-generation annotations (`riverpod_generator`) for safety, testability, and deterministic lifecycle control:

1. **AsyncNotifier / Notifier**:
   - Used for business state (e.g., `StoriesController`, `ReaderProgressController`, `AuthController`).
   - Handles `AsyncValue<T>` to natively manage `loading`, `data`, and `error` states without boilerplate.
2. **AutoDispose**:
   - Presentation controllers auto-dispose when the corresponding screen unmounts, preventing memory retention of heavy reader sections.
3. **Provider Scoping & Overrides**:
   - Repositories (`storyRepositoryProvider`, `progressRepositoryProvider`) are abstract interfaces injected via Riverpod, allowing seamless swapping with mocks during unit and widget tests.

```dart
@riverpod
class StoriesController extends _$StoriesController {
  @override
  FutureOr<List<Story>> build() async {
    final repository = ref.watch(storyRepositoryProvider);
    return repository.getAllStories();
  }

  void filterByCategory(String? categoryId) { ... }
  void search(String normalizedQuery) { ... }
}
```

---

## 4. Navigation & Route Architecture

Navigation is governed by **GoRouter** with declarative URL paths supporting both Mobile deep-linking and Web browser navigation:

| Path | Screen / Destination | Guard / Access Policy |
| :--- | :--- | :--- |
| `/` | `HomeScreen` (Hero, Quotes, Category shortcuts, Resume bar) | Public |
| `/stories` | `StoriesScreen` (Live search, Category chips, 127 cards) | Public |
| `/stories/:id` | `ReaderScreen` (Full biography modal / screen) | Public (Deep-linkable) |
| `/progress` | `ProgressScreen` (Stats, completed stories, category coverage) | Public (Guest UID / Auth) |
| `/bookmarks` | `BookmarksScreen` (Saved companions) | Public (Guest UID / Auth) |
| `/timeline` | `TimelineScreen` (14 Historical milestones) | Public |
| `/wisdom` | `WisdomScreen` (3 Core lessons) | Public |
| `/references` | `ReferencesScreen` (10 Core reference works) | Public |
| `/auth` | `AuthModal` / `AuthScreen` (Google, Email, Link guest) | Public |
| `/admin` | `AdminDashboardScreen` | **Admin Guard** (Token claim `admin == true`) |
| `/admin/stories/new` | `StoryEditorScreen` | **Admin Guard** |
| `/admin/stories/:id/edit` | `StoryEditorScreen` | **Admin Guard** |

### 4.1 Route Guards & Directionality
- **Admin Guard**: The router checks the authenticated user's Firebase token claims. If `claims['admin'] != true`, navigation redirects to `/` with an access error notice.
- **RTL Directionality**: The root `MaterialApp` is configured with `locale: Locale('ar')` and enforced `Directionality(textDirection: TextDirection.rtl)`.

---

## 5. Offline-First & Local Storage Strategy

### 5.1 Local Database as Single Source of Truth (SSOT)
The UI never binds directly to Firestore network streams for content display. Instead:
1. **Reads**: The UI reads directly from the local database (`Isar` or `Drift`). This ensures **zero-latency startup**, guaranteed offline availability, and zero redundant Firestore read costs.
2. **Synchronization**: A background `SyncCoordinator` queries Firestore for delta updates (`updatedAt > lastSyncTimestamp`) and writes changes into the local database.
3. **Mutations**: User writes (reading progress, bookmarks) are written to the local database immediately and appended to an atomic `SyncQueue`. When network connectivity is present, the queue flushes operations upstream to Firestore.

---

## 6. Migration Architecture

The migration from static HTML to production Firestore documents must be strictly deterministic, reversible, and auditable:

```
[ index.html ] 
      │
      ▼  (Step 1: Deterministic Extraction)
[ Intermediate Raw JSON Fixtures ]
      │  - stories.raw.json (127 items)
      │  - references.raw.json (10 items)
      │  - timeline.raw.json (14 items)
      │
      ▼  (Step 2: Canonical Normalization & Validation)
[ Intermediate Validated JSON Fixtures ]
      │  - Story schema validation (id slugification, citations arrays)
      │  - Duplicate ID and dangling reference checks
      │  - Arabic text normalization pre-computation
      │
      ▼  (Step 3: Idempotent Batch Migration Script)
[ Firestore Batch Writes ]
      │  - Uses document ID matching canonical slug (e.g., stories/abu-bakr)
      │  - Preserves legacyId (e.g., "bura'a" -> id: "bura-a", legacyId: "bura'a")
      │  - Verified against target counts (127 stories, 344 citations, 10 refs)
      ▼
[ Verification Report & Checkpoint Commit ]
```

---

## 7. Observability, Logging & Error Handling

1. **Error Hierarchy**:
   - `AppFailure` (abstract base):
     - `NetworkFailure` (offline, timeout, connection reset)
     - `AuthFailure` (cancelled, credential already in use, invalid email)
     - `StorageFailure` (local database read/write exception)
     - `SyncFailure` (retryable conflict, server reject)
     - `PermissionFailure` (unauthorized admin attempt)
2. **Crashlytics**: Captures fatal and non-fatal exceptions, breadcrumbs of navigation routes, and offline sync failure logs.
3. **Analytics**: Tracks high-level engagement (story opened, biography completed, category finished, achievement unlocked) without logging personally identifiable user data.

---

## 8. Admin Dashboard Architecture (Flutter Web)

The Admin Dashboard runs as an authorized Flutter Web application (or mobile admin module):
- **Role Enforcement**: Operates only when Firebase Auth issues a token where `token.claims['admin'] == true`.
- **Content Operations**:
  - Full CRUD on Stories, Categories, Timeline Milestones, Reference Works, Quotes, and Wisdom.
  - Draft vs. Published status toggling (`isPublished: false` hides draft stories from standard user queries).
  - Version incrementing (`version: 2`) and audit logging (`lastUpdatedBy: uid`, `lastUpdatedAt: timestamp`).
- **No Direct Mutation APIs**: Web Admin mutations execute via standard authenticated Firestore SDK calls guarded by server-side Firestore Security Rules.
