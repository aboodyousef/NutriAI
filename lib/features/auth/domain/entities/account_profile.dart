/// Account identity stored in the Firestore `users/{uid}` document.
///
/// Authentication state comes from Firebase Auth. This entity is the typed
/// profile document that supplies the user's persisted display name, email and
/// creation time to the rest of the app.
class AccountProfile {
  const AccountProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.createdAt,
  });

  /// The authenticated UID; also the Firestore document ID.
  final String uid;

  /// The account email captured in the profile document. May be empty when the
  /// authentication provider does not expose one.
  final String email;

  /// The user's persisted display name. May be empty.
  final String displayName;

  /// When the profile document was created, when available.
  final DateTime? createdAt;

  /// Whether a usable display name is present.
  bool get hasDisplayName => displayName.trim().isNotEmpty;

  /// Whether a usable email is present.
  bool get hasEmail => email.trim().isNotEmpty;

  AccountProfile copyWith({
    String? email,
    String? displayName,
    DateTime? createdAt,
  }) {
    return AccountProfile(
      uid: uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
