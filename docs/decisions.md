# Siyar Al-Sahaba — Architecture Decision Records (ADRs)

**Document Version**: 1.0.0  
**Phase**: 01 — Architecture & Technical Design  
**Status**: Ready for Human Approval  
**Author**: Antigravity  

---

## ADR-01: Feature-First Clean Architecture with Flutter Riverpod and GoRouter

### Context & Problem Statement
The application encompasses distinct domains: reading biographies, historical timeline navigation, user progress, achievements, offline synchronization, and administrative content management. A naive layered architecture (`/screens`, `/models`, `/services`) leads to severe coupling and file bloat as the app expands.

### Decision
Adopt a **Feature-First Architecture** (`lib/features/{feature_name}/[domain|data|presentation]`), powered by **Flutter Riverpod (2.x)** for dependency injection and state management, and **GoRouter** for declarative navigation.

### Alternatives Considered
- *BLoC*: Highly structured, but introduces substantial ceremony and boilerplate for simple reading screens.
- *Provider*: Lacks compile-time safety, auto-dispose mechanics, and robust asynchronous dependency graph management.

### Consequences
- High code organization; each feature is self-contained and testable in isolation.
- Presentation controllers automatically dispose when reader sheets close, preventing memory retention.

### Security Implications
- Allows strict route-level protection (`AdminGuard`) evaluated before mounting administrative widgets.

### Cost & Performance Implications
- Minimizes unnecessary widget rebuilds; scoped providers only rebuild dependent UI fragments.

### Migration Implications
- Provides a clean landing zone for migrated content services and repositories.

---

## ADR-02: Local Database as Single Source of Truth (SSOT) with Delta Sync

### Context & Problem Statement
Binding Flutter UI components directly to live Firestore document streams (`snapshots()`) creates heavy network dependency, prevents offline reading, and generates large read bills whenever users reopen the application.

### Decision
Establish the **Local Database (`Isar` / `Drift`) as the sole Single Source of Truth (SSOT)** for UI presentation. The mobile client queries local storage for all reading views. Firestore is queried only during background delta synchronization (`updatedAt > lastLocalSync`).

### Alternatives Considered
- *Firestore Default Offline Persistence*: Useful, but does not provide structured local querying, full-text Arabic search, or deterministic multi-entity transactions for complex achievement checks.
- *Pure In-Memory Cache with SharedPreferences*: Inadequate for 127 structured biographies with sections and citations.

### Consequences
- Zero-latency application startup.
- Complete functionality in offline mode.
- Requires maintenance of local schemas and an idempotent sync engine.

### Security Implications
- Local database holds cached copies of public stories and user-owned progress. Does not store sensitive tokens.

### Cost & Performance Implications
- **Enormous Cost Savings**: An active user reading 10 stories a day generates **zero** Firestore reads for reading cached content, rather than hundreds of reads per session.

### Migration Implications
- The initial app launch seeds the local database from a pre-packaged asset bundle or one-time cloud sync.

---

## ADR-03: Canonical Identifier Strategy with Legacy Slug Aliasing

### Context & Problem Statement
The Phase 00 audit identified that Card #41 (Al-Bara' ibn Malik) uses the identifier `bura'a`. The embedded apostrophe is problematic in Firestore document paths, web URL routing (`/stories/bura'a`), and certain shell tooling. Furthermore, card slugs like `othman` vs `uthman-*` and `khwla` vs `khawla-*` exhibit minor orthographic variances.

### Decision
1. Introduce **Canonical Document Identifiers**: Clean, URL-safe kebab-case strings using lowercase ASCII and hyphens (e.g. `bura-a`).
2. Persist `legacyId` (`"bura'a"`) in the document payload.
3. Maintain an alias lookup map in the repository layer so requests for `/stories/bura'a` seamlessly resolve to `bura-a`.
4. **Never alter historical names or body text**: The display name remains untouched as `البراء بن مالك`.

### Alternatives Considered
- *Force rename without alias*: Breaks any existing bookmarks or external web links referencing the original slug.
- *Keep apostrophe in Firestore document ID*: Risks URL escaping and router parse exceptions on Flutter Web.

### Consequences
- Guaranteed URL-safe, clean Firestore document paths.
- 100% backward compatibility with legacy references.

### Security Implications
- Eliminates potential injection or escaping ambiguities in document paths and query parameters.

### Cost & Performance Implications
- Zero performance overhead; map lookup is $O(1)$ in-memory.

### Migration Implications
- The data migration script automatically generates the canonical ID while recording the legacy ID.

---

## ADR-04: Server-Side Custom Claims for Admin Authorization

### Context & Problem Statement
Administrative functions (publishing stories, editing content, archiving biographies) require strict authorization. Checking an `isAdmin` boolean field on a user document in client code is fundamentally insecure and trivial to bypass.

### Decision
Use **Firebase Authentication Custom Claims** (`request.auth.token.admin == true`) as the sole authority for administrative privileges.
- Admin status is granted exclusively via the Firebase Admin SDK using a secure server environment or service account.
- Firestore Security Rules enforce `request.auth.token.admin == true` on all write operations across public content collections.
- The Admin Web Dashboard checks this token claim before granting access to editing interfaces.

### Alternatives Considered
- *Hardcoded email checks in Firestore Rules*: Inflexible, insecure if email verification is lax, and exposes admin identities in client-downloadable rules.
- *Firestore `admins/{uid}` document lookup*: Consumes extra Firestore document reads on every mutation rule evaluation.

### Consequences
- Maximum security: Token claims are cryptographically signed by Firebase Auth and cannot be forged by clients.
- When an admin claim is revoked or granted, the user must refresh their ID token (`getIdToken(true)`).

### Security Implications
- Satisfies non-negotiable security invariant: backend authorization is the sole source of truth.

### Cost & Performance Implications
- Custom claims are bundled into the user's JWT token, adding **zero Firestore reads** during security rule evaluation.

### Migration Implications
- Bootstrap admin account will be provisioned during Phase 02/03 setup.

---

## ADR-05: Debounced & Monotonic Reading Progress Tracking

### Context & Problem Statement
Writing scroll position to Firestore on every scroll frame would trigger dozens of writes per minute, exhausting quotas, draining battery, and introducing network latency. Furthermore, an out-of-order stale write could erroneously mark a completed biography as uncompleted.

### Decision
1. **Local Instant Write**: Save progress to the local database immediately.
2. **Debounced Network Sync**: Flush progress to Firestore only when:
   - The user closes the reader sheet.
   - Throttled with a 15-second debounce during active reading.
3. **Monotonic Progress Enforcement**: Once `isCompleted == true`, subsequent reads cannot reset `isCompleted` to `false`.

### Alternatives Considered
- *Real-time continuous sync*: Excessive Firestore write costs with zero tangible UX benefit.
- *Sync only on app exit*: Risk of data loss if OS abruptly terminates the process.

### Consequences
- Battery-friendly, bandwidth-efficient reading experience.
- Reliable cross-device progress synchronization without race conditions.

### Security Implications
- Firestore Rules restrict progress writes strictly to `users/{uid}/progress/{storyId}` matching `request.auth.uid`.

### Cost & Performance Implications
- Reduces Firestore progress writes by **over 95%** compared to continuous tracking.

### Migration Implications
- Schema provides clean default progress states for all 127 companions.

---

## ADR-06: Deterministic Two-Stage Data Migration Pipeline

### Context & Problem Statement
Converting 127 biographies, 344 citations, 14 timeline events, and 10 references from monolithic HTML into Firestore documents risks data loss, diacritic corruption, or manual editing errors if performed through ad-hoc scripts.

### Decision
Implement a **Strict Two-Stage Migration Pipeline**:
1. **Stage 1: Deterministic Extraction**: A pure Python parser extracts `index.html` into immutable, human-reviewable JSON fixtures (`stories.raw.json`, `references.raw.json`, etc.).
2. **Stage 2: Validation & Idempotent Import**: A validation script tests all entities against strict JSON schemas, verifies 127/127 counts and citation arrays, and uploads to Firestore using idempotent batch writes (`SetOptions(merge: true)`).

### Alternatives Considered
- *Direct runtime scraping from Flutter*: Unreliable, tightly couples the app to the legacy HTML, and lacks an audit checkpoint.
- *Manual entry via Admin Dashboard*: Prone to human error, extremely time-consuming, and violates content integrity invariants.

### Consequences
- The migration is 100% reproducible and verifiable with cryptographic file hashes.
- Clean intermediate fixtures serve as offline fallback assets.

### Security Implications
- Import scripts run with Admin SDK credentials in an isolated local environment; no production credentials are exposed.

### Cost & Performance Implications
- The 127 stories and associated data are imported in a single batch script taking under 10 seconds and costing ~160 Firestore writes total.

### Migration Implications
- Directly forms the implementation plan for Phase 05 (Data Migration).

---

## ADR-07: Local Packaging of Classical Arabic Typography & Procedural Textures

### Context & Problem Statement
The visual identity of Siyar Al-Sahaba is deeply tied to three classical typefaces (Aref Ruqaa, Amiri, Amiri Quran) and manuscript textures. Relying on Google Fonts CDN means that in offline mode, the app would revert to generic system sans-serif fonts, destroying the manuscript experience.

### Decision
Package the true TTF font binaries (`Aref Ruqaa`, `Amiri`, `Amiri Quran`) directly inside Flutter's `assets/fonts/` bundle, and implement the geometric Islamic lattice and parchment grain via local vector assets and shaders.

### Alternatives Considered
- *Runtime font download on first launch*: Fails completely if the user first launches the app without internet connectivity.
- *System font fallback*: Severely degrades the artistic and historical presentation of the application.

### Consequences
- Increases app bundle size by ~2.5 MB (negligible on modern mobile devices).
- 100% offline visual fidelity with instantaneous font rendering.

### Security Implications
- Eliminates third-party font tracking and external network dependencies.

### Cost & Performance Implications
- Zero network requests for fonts; eliminates Flash of Unstyled Text (FOUT).

### Migration Implications
- Assets documented in Phase 00 (`docs/asset-inventory.md`) are directly transferred into the Flutter asset directory during mobile foundation setup.
