/// Domain model representing an authenticated user in Siyar Al-Sahaba.
class AppUser {
  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool isAnonymous;
  final bool isAdmin;
  final DateTime? createdAt;
  final DateTime? lastSignInAt;

  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    required this.isAnonymous,
    this.isAdmin = false,
    this.createdAt,
    this.lastSignInAt,
  });

  AppUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    bool? isAnonymous,
    bool? isAdmin,
    DateTime? createdAt,
    DateTime? lastSignInAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      isAdmin: isAdmin ?? this.isAdmin,
      createdAt: createdAt ?? this.createdAt,
      lastSignInAt: lastSignInAt ?? this.lastSignInAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppUser &&
        other.uid == uid &&
        other.email == email &&
        other.displayName == displayName &&
        other.photoUrl == photoUrl &&
        other.isAnonymous == isAnonymous &&
        other.isAdmin == isAdmin;
  }

  @override
  int get hashCode {
    return Object.hash(uid, email, displayName, photoUrl, isAnonymous, isAdmin);
  }

  @override
  String toString() {
    return 'AppUser(uid: $uid, email: $email, isAnonymous: $isAnonymous, isAdmin: $isAdmin)';
  }
}
