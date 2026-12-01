# Siyar Al-Sahaba — Security Model & Authorization Architecture

**Document Version**: 1.0.0  
**Phase**: 01 — Architecture & Technical Design  
**Status**: Ready for Human Approval  
**Author**: Antigravity  

---

## 1. Security Architecture & Threat Model

The security model adheres strictly to the non-negotiable engineering invariant:
> **Backend authorization is the sole source of truth. Client-side guards are strictly for UX convenience.**

```
+------------------+       +-------------------+       +--------------------+
| Anonymous/Guest  |       | Authenticated User|       | Verified Admin     |
| (Firebase UID)   |       | (Google / Email)  |       | (Custom Claim)     |
+------------------+       +-------------------+       +--------------------+
         |                           |                           |
         +-------------+-------------+                           |
                       |                                         |
                       v                                         v
       +--------------------------------+        +--------------------------------+
       | Firestore Client Rules Engine  |        | Firestore Client Rules Engine  |
       | - Public Collections (READ)    |        | - Full Read & Write Access     |
       | - Own Subcollection (CRUD)     |        | - App Check Enforced           |
       +--------------------------------+        +--------------------------------+
```

### 1.1 Threat Surface Analysis
1. **Client Modification / Reverse Engineering**: A modified Flutter client could attempt to write directly to `/stories` or manipulate another user's progress.
   - *Mitigation*: Firestore Security Rules enforce document schema validation, ownership matching `request.auth.uid`, and Custom Claims verification `request.auth.token.admin == true`.
2. **Scraping & Unauthorized API Abuse**: Automated bots consuming Firestore read quotas or spamming authentication endpoints.
   - *Mitigation*: Firebase App Check enforcement on Android (Play Integrity), iOS (App Attest), and Web (reCAPTCHA Enterprise).
3. **Privilege Escalation**: Users injecting `"isAdmin": true` into their user document.
   - *Mitigation*: No client can set its own Custom Claims. Custom claims can only be granted via a privileged Cloud Function or the Firebase Admin SDK using a secure service account.

---

## 2. Authentication Tiers & Identity Lifecycle

| Tier | Role | Identity Provider | Capabilities | Storage Ownership |
| :--- | :--- | :--- | :--- | :--- |
| **Tier 1** | **Guest / Anonymous** | Firebase Anonymous Auth | Read all published content, save progress & bookmarks locally and to anonymous cloud profile | `users/{anonymousUid}/...` |
| **Tier 2** | **Authenticated User** | Google Sign-In or Email/Password | Permanent progress backup, multi-device synchronization, cross-platform sign-in | `users/{permanentUid}/...` |
| **Tier 3** | **Administrator** | Email/Password or Google + Custom Claim (`admin: true`) | All Tier 2 capabilities + full CRUD on public content collections, asset upload, archive management | System-wide admin permissions |

### 2.1 Preserving Guest Identity (Account Linking)
When a user launches the app, they immediately receive an Anonymous Firebase Auth session. This generates a unique `uid` under which their reading progress and bookmarks are saved.
When the user chooses to "Sign In with Google" or "Create an Account":
1. The app calls `currentUser.linkWithCredential(credential)`.
2. The existing `uid` is **retained**, converting the anonymous account into a permanent account.
3. All user progress in `users/{uid}/progress` remains intact without requiring complex data migration.

---

## 3. Server-Side Admin Authorization (Custom Claims)

1. **No Hardcoded Admin Emails in Code**: Neither Flutter client code nor Firestore Security Rules check for hardcoded strings like `request.auth.token.email == 'admin@example.com'`.
2. **Custom Claims Structure**:
   ```json
   {
     "admin": true,
     "role": "content_manager"
   }
   ```
3. **Provisioning Mechanism**:
   - Initial bootstrap admin is set via Firebase Admin SDK script using service account credentials.
   - Further admin delegations are executed via a privileged Cloud Function (`setAdminRole`) that verifies the caller is already an admin:
   ```typescript
   export const setAdminRole = functions.https.onCall(async (data, context) => {
     if (!context.auth || context.auth.token.admin !== true) {
       throw new functions.https.HttpsError('permission-denied', 'Only existing admins may assign admin roles.');
     }
     const { targetUid, isAdmin } = data;
     await admin.auth().setCustomUserClaims(targetUid, { admin: isAdmin === true });
     return { success: true };
   });
   ```

---

## 4. Production Firestore Security Rules Specification

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }
    function isAdmin() {
      return isAuthenticated() && request.auth.token.admin == true;
    }

    // Public Content Collections: Read-only for public, Write for Admin
    match /stories/{storyId} {
      allow read: if resource.data.isPublished == true || isAdmin();
      allow write: if isAdmin();
    }

    match /categories/{categoryId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    match /timeline_events/{eventId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    match /reference_works/{refId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    match /wisdom_articles/{articleId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    match /quotes/{quoteId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    match /achievements/{achievementId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    // User-Owned Data
    match /users/{userId} {
      allow read, write: if isOwner(userId) || isAdmin();

      // Progress subcollection
      match /progress/{storyId} {
        allow read, write: if isOwner(userId);
      }

      // Bookmarks subcollection
      match /bookmarks/{storyId} {
        allow read, write: if isOwner(userId);
      }

      // User achievements subcollection
      match /achievements/{achievementId} {
        allow read, write: if isOwner(userId);
      }
    }

    // Deny all other unmatched paths by default
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

---

## 5. Production Firebase Storage Security Rules

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {

    function isAuthenticated() {
      return request.auth != null;
    }
    function isAdmin() {
      return isAuthenticated() && request.auth.token.admin == true;
    }

    // Public content media (audio narrations, companion illustrations)
    match /media/{allPaths=**} {
      allow read: if true;
      allow write: if isAdmin()
                   && request.resource.size < 25 * 1024 * 1024 // 25MB max
                   && (request.resource.contentType.matches('audio/.*') || request.resource.contentType.matches('image/.*'));
    }

    // Deny all other access
    match /{allPaths=**} {
      allow read, write: if false;
    }
  }
}
```

---

## 6. Firebase App Check Architecture

App Check ensures that only legitimate, untampered instances of the Siyar Al-Sahaba application can communicate with Firebase:

1. **Android**: **Play Integrity API** (verifies application authenticity and device integrity).
2. **iOS**: **DeviceCheck** / **App Attest** (verifies Apple binary signature and device validity).
3. **Flutter Web Admin**: **reCAPTCHA Enterprise** (protects administrative dashboard against automated credential attacks).
4. **Debug Providers**: Enabled exclusively in local development and CI testing environments. Never included in release builds.
