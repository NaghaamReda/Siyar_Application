/// Authoritative regional configuration for Siyar Al-Sahaba Firebase cloud services.
///
/// Production Architecture:
/// - Cloud Functions (Serverless Compute): `me-central1`
/// - Cloud Storage (Media / Assets Bucket): `me-central1`
/// - Cloud Firestore (Default Document Database): `me-central2`
abstract final class FirebaseRegions {
  /// Cloud Functions serverless execution and compute region.
  static const String functionsRegion = 'me-central1';

  /// Cloud Firestore default document database region.
  static const String firestoreRegion = 'me-central2';

  /// Cloud Storage media bucket region.
  static const String storageRegion = 'me-central1';
}
