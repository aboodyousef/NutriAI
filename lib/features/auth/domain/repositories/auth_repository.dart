import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/domain/entities/auth_session.dart';

/// Contract for authentication and account profile persistence.
///
/// Implementations must not expose Firebase SDK types to callers. Firebase Auth
/// owns the session; the Firestore `users/{uid}` document owns profile fields.
abstract interface class AuthRepository {
  /// The currently signed-in user, or `null` when no user is signed in.
  AuthUser? get currentUser;

  /// Emits the current user and every subsequent authentication state change.
  Stream<AuthUser?> get authStateChanges;

  /// Signs in an existing account.
  Future<AuthSession> signIn({required String email, required String password});

  /// Creates a new account and prepares its profile document.
  Future<AuthSession> signUp({
    required String email,
    required String password,
    required String displayName,
  });

  /// Signs the current user out.
  Future<void> signOut();

  /// Sends a password reset email to [email].
  Future<void> sendPasswordResetEmail({required String email});

  /// Reads, reconciles, or creates the current user's profile document.
  ///
  /// Returns `null` when no user is signed in or Firestore cannot complete the
  /// operation. This never discards an authenticated session, so the caller can
  /// retry the secondary step later.
  Future<AccountProfile?> ensureUserProfile();

  /// Updates the signed-in user's display name in Firestore.
  ///
  /// Firebase Auth's display name is updated best-effort after the profile
  /// write succeeds; Firestore remains the profile source of truth.
  Future<AccountProfile?> updateProfileDisplayName(String displayName);
}
