# Siyar Al-Sahaba — Firebase Foundation Setup & Environment Guide

**Document Version**: 1.1.0 (Hardened)  
**Phase**: 02 — Firebase Foundation  
**Status**: Configured & Hardened (Pending Human Live Project Re-Authentication)  
**Author**: Antigravity  

---

## 1. Overview & Architecture Strategy

Phase 02 establishes the production-ready Firebase foundation for Siyar Al-Sahaba. The setup enforces strict separation of environments:
- **Development**: Fully functional offline via the **Firebase Local Emulator Suite** (`auth:9099`, `firestore:8080`, `storage:9199`, `functions:5001`).
- **Production**: Connected to live Cloud Firestore, Firebase Authentication, Cloud Storage, App Check, and Cloud Functions.

All configuration files (`firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json`, `storage.rules`, and `functions/`) are committed directly to the repository as infrastructure-as-code.

---

## 2. Project Linking Status & Verification

An inspection of the workspace identified an existing Android configuration file at `android/app/google-services.json`:
- **Project Number**: `119118406738`
- **Project ID**: `siyar-sahaba`
- **Storage Bucket**: `siyar-sahaba.firebasestorage.app`
- **Package Name**: `com.siyar.alsahaba.siyar_al_sahaba`

### Current Status:
- `.firebaserc` has been established in the project root pointing `default` to `siyar-sahaba`.
- `lib/core/firebase/firebase_options.dart` has been updated with these verified project identifiers.
- **Human Action Required**: The local Firebase CLI session expired with HTTP 401 Unauthenticated for account `hanaeisado@gmail.com`. The human operator must run `firebase login --reauth` to enable live CLI deployments.

---

## 3. App Check Architecture & Registration Requirements

> [!WARNING]
> **Do not enforce App Check in the Firebase Console prematurely!**  
> If App Check enforcement is enabled before apps are properly registered, all legitimate user requests will be rejected by Cloud Firestore and Storage.

### 3.1 Environment Separation
1. **Development / Local Emulators**:
   - App Check is **disabled** (`enableAppCheck: false`) to avoid interfering with local automated testing and emulator suites.
2. **Production Code Guard**:
   - In `lib/core/config/app_environment.dart`, `AppConfig.production()` keeps `enableAppCheck: false` by default.
   - It should only be toggled to `true` after completing the registration steps below.
3. **Web Support**:
   - On Flutter Web, App Check requires a valid Google reCAPTCHA v3 or Enterprise site key passed via `AppConfig(recaptchaV3SiteKey: '...')` or `--dart-define=RECAPTCHA_SITE_KEY=...`. If empty, web App Check activation is safely skipped.

### 3.2 Firebase Console Registration Checklist (Before Enforcement)
- [ ] **Android**: Register app SHA-256 fingerprint under Firebase Console → Project Settings → App Check → Play Integrity.
- [ ] **iOS**: Register Apple Team ID and configure Apple DeviceCheck / App Attest key.
- [ ] **Web Admin**: Generate a reCAPTCHA Enterprise key in Google Cloud Console and register under Firebase App Check → Web.

---

## 4. Platform-Safe Crashlytics & Observability

FlutterFire plugins have varying platform support:
- **`firebase_crashlytics`** natively supports: **Android, iOS, macOS**.
- **`firebase_crashlytics`** DOES NOT support: **Flutter Web, Windows, Linux**.

### Implementation Hardening
`FirebaseInitializer` checks `FirebaseInitializer.isCrashlyticsSupported`:
```dart
static bool get isCrashlyticsSupported {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}
```
- On **Android / iOS**: Uncaught Flutter errors and asynchronous platform dispatcher errors are reported directly to Firebase Crashlytics.
- On **Flutter Web**: Observability routes through standard Flutter diagnostic presentation (`FlutterError.presentError`) and logs error telemetry events via `firebase_analytics` (`logEvent(name: 'app_error')`), which fully supports Web.

---

## 5. Initial Admin Bootstrap Protocol (Breaking Circular Dependency)

### The Circular Dependency Problem
In `functions/src/index.ts`, the callable function `setAdminRole` strictly enforces:
```typescript
const callerIsAdmin = request.auth.token.admin === true;
if (!callerIsAdmin) throw new HttpsError('permission-denied', ...);
```
If no administrator accounts exist initially, no user can call `setAdminRole` to create the first admin.

### The Secure Solution (Server-Side CLI Bootstrap)
We provide a standalone administrative CLI tool at `functions/scripts/bootstrap-admin.ts` that bypasses client endpoints completely and operates directly with server-level Admin SDK credentials:

```bash
cd functions
npm run bootstrap-admin -- <user-uid-or-email>
```

#### How it works:
1. Authenticates locally using Google Application Default Credentials (`gcloud auth application-default login`), service account keys, or the local Auth Emulator.
2. Looks up the user by email or UID via `admin.auth().getUserByEmail()`.
3. Directly writes `{ admin: true }` into the target user's Custom Claims.
4. **Security Invariant Preserved**:
   - Zero client-side flags (`isAdmin`) trusted.
   - Zero modifications to production `firestore.rules`.
   - Zero unauthenticated backdoor endpoints created.

---

## 6. Required Human Actions Summary

| Action | Command | Purpose |
| :--- | :--- | :--- |
| **1. Re-authenticate CLI** | `firebase login --reauth` | Re-establishes OAuth token for deployments |
| **2. Refresh FlutterFire Config** | `flutterfire configure --project=siyar-sahaba` | Fetches iOS `GoogleService-Info.plist` and updates web config |
| **3. Deploy Rules & Indexes** | `firebase deploy --only firestore:rules,firestore:indexes,storage` | Deploys security boundaries to live cloud project |
| **4. Deploy Functions** | `cd functions && npm run build && firebase deploy --only functions` | Deploys `healthCheck` and `setAdminRole` |
| **5. Bootstrap First Admin** | `cd functions && npm run bootstrap-admin -- your-email@domain.com` | Grants initial administrative custom claim |
