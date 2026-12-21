/// The authenticated user exposed by the app's authentication service.
///
/// This model intentionally contains no Firebase SDK types so presentation and
/// feature code can consume authentication state without importing
/// `firebase_auth` directly.
class AuthUser {
  const AuthUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = false,
    this.creationTime,
    this.lastSignInTime,
  });

  /// The unique user identifier assigned by Firebase Authentication.
  final String uid;

  /// The user's email address, when one is associated with the account.
  final String? email;

  /// The display name stored on the account, when one has been set.
  final String? displayName;

  /// The account photo URL, when one has been set.
  final String? photoUrl;

  /// Whether the user's email address has been verified.
  final bool emailVerified;

  /// When the account was created, when known.
  final DateTime? creationTime;

  /// When the user last signed in, when known.
  final DateTime? lastSignInTime;
}
