import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';

/// The result of a successful sign-in or registration.
///
/// Authentication and profile provisioning are separate systems. A session is
/// still valid when the optional Firestore profile document could not be
/// prepared; [profileSynced] reports whether that secondary step succeeded so
/// the presentation layer can inform the user without discarding the session.
class AuthSession {
  const AuthSession({
    required this.user,
    this.profile,
    this.profileSynced = false,
  });

  /// The authenticated user.
  final AuthUser user;

  /// The typed Firestore profile loaded or created for this session.
  final AccountProfile? profile;

  /// Whether the user's Firestore profile document was read or created
  /// successfully during this session.
  final bool profileSynced;
}
