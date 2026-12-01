# Siyar Al-Sahaba — Authentication Architecture & Identity Lifecycle (Phase 03)

**Document Version**: 1.0.0  
**Phase**: 03 — Authentication  
**Status**: Implemented & Validated  
**Author**: Antigravity  

---

## 1. Overview & Core Invariants

Phase 03 establishes the complete authentication and identity layer for Siyar Al-Sahaba.
The implementation adheres strictly to four non-negotiable architectural invariants:

1. **Guest First-Class Citizen**: Anonymous users can explore the entire app, read biographies, bookmark companions, and accumulate progress without forced registration.
2. **Zero-Loss Account Upgrade (UID Preservation)**: Upgrading from an anonymous guest to a permanent account (Google or Email/Password) calls `linkWithCredential`, preserving the exact same Firebase UID and retaining all local and cloud-synced progress.
3. **Backend-Enforced Role Security**: Administrative status (`user.isAdmin`) is resolved from Firebase Custom Claims (`token.claims['admin'] == true`). Client-side state is strictly used for route redirection and UI decoration, while Firestore Security Rules remain the ultimate authority.
4. **Resilient Conflict Handling**: Explicitly catches and translates credential conflicts (`credential-already-in-use`) into user-safe Arabic guidance without corrupting local data.

---

## 2. Architecture & File Structure

```
lib/
├── features/auth/
│   ├── domain/
│   │   ├── app_user.dart              # Immutable domain entity (uid, email, isAnonymous, isAdmin)
│   │   ├── auth_failure.dart          # Typed failures with toArabicMessage() mappings
│   │   └── auth_repository.dart       # Abstract contract for all authentication flows
│   │
│   ├── data/
│   │   └── firebase_auth_repository.dart # Concrete Firebase Auth & Google Sign-In implementation
│   │
│   └── presentation/
│       ├── auth_providers.dart        # Riverpod providers & Notifier AuthController
│       ├── login_screen.dart          # Classical manuscript-styled login screen
│       ├── register_screen.dart       # New account registration screen
│       ├── account_linking_dialog.dart# Dialog for upgrading guest to permanent account
│       └── forgot_password_dialog.dart# Password reset request modal
│
├── core/
│   └── router/
│       └── app_router.dart            # GoRouter with authentication refresh listenable & admin guard
│
└── screens/
    └── home_screen.dart               # Home screen with live auth identity card & actions
```

---

## 3. Implemented Authentication Flows

| Flow | Mechanism | Behavior & State |
| :--- | :--- | :--- |
| **Anonymous Guest** | `FirebaseAuth.signInAnonymously()` | Issues anonymous Firebase UID; initializes `users/{uid}` profile with `isAnonymous: true`. |
| **Email Login** | `FirebaseAuth.signInWithEmailAndPassword()` | Authenticates existing user; updates `lastSignInAt` in Firestore. |
| **Email Register** | `FirebaseAuth.createUserWithEmailAndPassword()` | Creates account; updates display name; creates `users/{uid}` document with `createdAt`. |
| **Google Sign-In** | `GoogleSignIn.signIn()` + `signInWithCredential()` | Performs native OAuth flow; connects Google account; synchronizes user profile. |
| **Guest Upgrade (Email)**| `User.linkWithCredential(EmailAuthProvider)` | Links credentials to active guest account; **preserves original UID**; updates `isAnonymous: false`. |
| **Guest Upgrade (Google)**| `User.linkWithCredential(GoogleAuthProvider)` | Links Google OAuth to active guest account; **preserves original UID**; updates profile. |
| **Password Reset** | `FirebaseAuth.sendPasswordResetEmail()` | Sends official localized password reset email. |
| **Sign Out** | `FirebaseAuth.signOut()` + `GoogleSignIn.signOut()` | Clears active session and revokes cached tokens. |
| **Token Refresh** | `User.getIdTokenResult(true)` | Checks Custom Claims to detect real-time administrative status changes. |

---

## 4. Guest Lifecycle & Conflict Resolution

### 4.1 UID Preservation Flow
```
[ User opens app as Guest ]
       │
       ▼
Firebase generates UID: "guest_abc_123"
Local & cloud progress saved under "users/guest_abc_123"
       │
       ▼  (User decides to upgrade)
[ Link Account with Google or Email ]
       │
       ▼
Firebase calls currentUser.linkWithCredential(credential)
       │
       ├── SUCCESS: UID remains "guest_abc_123" (isAnonymous: false)
       │            All local reading progress and bookmarks remain linked!
       │
       └── CONFLICT: Email is already registered with another account
            └── Catches 'credential-already-in-use' / 'provider-already-linked'
            └── Throws CredentialAlreadyLinkedFailure
            └── UI explains: "هذا الحساب مسجل مسبقًا. يمكنك تسجيل الدخول بحسابك القديم مباشرة."
            └── Guest account remains intact without silent data loss!
```

---

## 5. Security & Route Protection

1. **Password Safety**: Passwords are never logged, cached, or stored in Firestore.
2. **Server-Side Admin Claims**: The `AppUser.isAdmin` getter inspects `idTokenResult.claims['admin'] == true`.
3. **Route Guards**:
   - `/admin` checks `user != null && user.isAdmin`. If false, redirects to `/`.
   - Access attempts without claims are blocked at the route level, and blocked at the data level by `firestore.rules`.
4. **Closed Firestore Rules**: Normal users can only read and write to their own subcollection `users/{request.auth.uid}/**`.

---

## 6. Profile Lifecycle & Merging Invariants

1. **Non-Destructive Upgrade**: When an anonymous account is linked to Email/Password or Google, `_syncUserProfile` uses `SetOptions(merge: true)`.
2. **Guest Data Preservation**: All guest-safe attributes (such as bookmarks, reading history, reading settings) persist untouched in `users/{uid}`.
3. **Zero Duplicate Documents**: Because `linkWithCredential` retains the original UID, the document path `users/{uid}` remains identical. No second document is created.
4. **No Destructive Replacement**: The application never invokes full document replacement (`set()` without merge) or document deletion during an account upgrade.
5. **No Password Stored**: Passwords and raw credentials are never persisted to Firestore or client-side storage.

---

## 7. Google Sign-In Platform Matrix & Human Action Requirements

| Platform | Code Implementation Status | Configuration & Keys Status | Exact Human Action Required in Firebase Console |
| :--- | :--- | :--- | :--- |
| **Android** | ✅ Fully Implemented (`google_sign_in` + `FirebaseAuthRepository`) | `google-services.json` present (`com.siyar.alsahaba` on `siyar-sahaba`) | **Register SHA-1 / SHA-256**: Obtain fingerprints via `gradlew signingReport` and add to Android app in Firebase Console. Without this, Android Google Sign-In throws `ApiException: 10`. |
| **iOS** | ✅ Fully Implemented (`google_sign_in` + `FirebaseAuthRepository`) | ⚠️ Not Configured in project | 1. Add iOS app (`com.siyar.alsahaba`) in Firebase Console.<br>2. Download `GoogleService-Info.plist` into `ios/Runner/`.<br>3. Add `CFBundleURLTypes` with `REVERSED_CLIENT_ID` into `ios/Runner/Info.plist`. |
| **Web** | ✅ Fully Implemented (`google_sign_in` + `FirebaseAuthRepository`) | ⚠️ Not Configured in project | 1. Obtain Web OAuth 2.0 Client ID from Firebase / Google Cloud Console.<br>2. Add `<meta name="google-signin-client_id" content="...">` to `web/index.html` or pass `clientId` to `GoogleSignIn()`. |

> [!WARNING]
> Production Google Sign-In is **NOT** claimed to be active. The Dart/Flutter code layer is complete and functional, but third-party OAuth provider registration requires the specific cryptographic fingerprints and console registrations detailed above. No artificial client IDs or SHA hashes have been fabricated.

---

## 8. Verification & Test Coverage

### 8.1 Firebase Auth & Firestore Emulator Integration Tests
Executed via `firebase emulators:exec --project siyar-sahaba --only 'auth,firestore' 'node test/integration/auth_emulator_test.mjs'`:
- **Test 1**: Anonymous sign-in creates real Firebase Auth user (`providerData.length === 0`).
- **Test 2**: Guest profile created in Firestore with guest-safe fields (`bookmarks`, `fontSizePreference`).
- **Test 3**: Account linking via `accounts:update` (linkWithCredential simulation) preserves **EXACT UID** (`guestUid === linkedUid`).
- **Test 4**: Profile lifecycle: `users/{uid}` safely merged with `merge: true`, guest fields preserved, exactly 1 document in Firestore (zero duplicate documents).
- **Test 5**: Credential conflict handling: attempt to link already-registered email fails with `EMAIL_EXISTS` (HTTP 400); active guest account is NOT deleted or abandoned.
- **Test 6**: Security & Claims: Admin role enforced by Custom Claims; passwords never stored in Firestore.

### 8.2 Flutter Unit & Widget Tests
Executed via `flutter test` (15/15 passed):
- `test/features/auth/auth_repository_test.dart` (8 tests): Anonymous sign-in, UID preservation, conflict handling (`CredentialAlreadyLinkedFailure`), weak password check, duplicate registration check, Google sign-in, sign out, Riverpod state transitions.
- `test/features/auth/routing_and_security_test.dart` (6 tests): Guest home screen access, permanent user access, route guard redirecting unauthorized users from `/admin`, verified admin access to `/admin`, Arabic failure message sanitization without server details, immutable user entity without password leaks.
- `test/widget_test.dart` (1 test): Root app smoke test with GoRouter.
