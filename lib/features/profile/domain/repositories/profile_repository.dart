import 'package:nutriai/features/profile/domain/entities/user_profile.dart';

/// Contract for the persistent profile preferences store.
///
/// Preferences live in the existing `users/{uid}` Firestore document. Every
/// operation is scoped by an explicit authenticated UID so a delayed write can
/// never be applied to a different account.
abstract interface class ProfileRepository {
  /// Loads the preferences stored in `users/{uid}`.
  ///
  /// Missing or malformed preference fields are restored to safe defaults.
  Future<UserProfile> loadPreferences(String uid);

  /// Persists the preference fields of `users/{uid}` without touching identity
  /// fields such as `uid`, `email`, `displayName`, or `createdAt`.
  Future<void> savePreferences(String uid, UserProfile preferences);
}
