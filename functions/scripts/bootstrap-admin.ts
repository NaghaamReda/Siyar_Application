import * as admin from 'firebase-admin';
import * as https from 'https';

/**
 * CLI Bootstrap Script to provision the initial Administrator.
 *
 * This script runs server-side with direct administrative credentials
 * (Application Default Credentials or local Auth Emulator), breaking the circular
 * dependency where setAdminRole requires an existing admin claim.
 *
 * Usage:
 *   npx ts-node scripts/bootstrap-admin.ts <uid-or-email>
 */

// If authenticating via local Application Default Credentials (ADC),
// attach the quota project header required by identitytoolkit.googleapis.com
if (!process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  const origRequest = https.request;
  (https as any).request = function (...args: any[]) {
    const opts = typeof args[0] === 'object' ? args[0] : (typeof args[1] === 'object' ? args[1] : null);
    if (opts) {
      const host = opts.hostname || opts.host || (typeof args[0] === 'string' ? args[0] : '');
      if (String(host).includes('identitytoolkit.googleapis.com') || (opts.path && String(opts.path).includes('identitytoolkit'))) {
        opts.headers = opts.headers || {};
        opts.headers['X-Goog-User-Project'] = process.env.GOOGLE_CLOUD_PROJECT || process.env.GCLOUD_PROJECT || 'siyar-sahaba';
      }
    }
    return origRequest.apply(https, args as any);
  };
}

async function main() {
  const target = process.argv[2];

  if (!target || target.trim() === '') {
    console.error('Error: Please specify a target user UID or email address.');
    console.error('Usage: npm run bootstrap-admin -- <user-uid-or-email>');
    process.exit(1);
  }

  // Initialize Firebase Admin SDK
  // Connects to local emulator if FIREBASE_AUTH_EMULATOR_HOST is set,
  // or uses Application Default Credentials for cloud project.
  if (admin.apps.length === 0) {
    admin.initializeApp({
      projectId: process.env.GOOGLE_CLOUD_PROJECT || process.env.GCLOUD_PROJECT || 'siyar-sahaba',
    });
  }

  try {
    let user: admin.auth.UserRecord;

    if (target.includes('@')) {
      console.log(`Looking up user by email: ${target}...`);
      user = await admin.auth().getUserByEmail(target);
    } else {
      console.log(`Looking up user by UID: ${target}...`);
      user = await admin.auth().getUser(target);
    }

    console.log(`Found user: ${user.email ?? 'No email'} (UID: ${user.uid})`);

    // Assign admin Custom Claim
    await admin.auth().setCustomUserClaims(user.uid, {
      admin: true,
      bootstrappedAt: new Date().toISOString(),
    });

    console.log(`SUCCESS: Admin role successfully granted to user ${user.uid}.`);

    // Re-verify the claims from server authoritative store
    const verifiedUser = await admin.auth().getUser(user.uid);
    console.log('--- Authoritative Verification ---');
    console.log(`User UID: ${verifiedUser.uid}`);
    console.log(`User Email: ${verifiedUser.email}`);
    console.log(`Claims: ${JSON.stringify(verifiedUser.customClaims)}`);
    console.log(`claims.admin === true: ${verifiedUser.customClaims?.admin === true}`);

    console.log('NOTE: The user must refresh their token (sign out and sign in or call getIdToken(true)) for changes to take effect.');
    process.exit(0);
  } catch (error: any) {
    console.error(`FAILED to bootstrap admin: ${error.message}`);
    process.exit(1);
  }
}

main();
