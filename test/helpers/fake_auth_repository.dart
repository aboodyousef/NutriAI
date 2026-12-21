import 'dart:async';

import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/domain/entities/auth_session.dart';
import 'package:nutriai/features/auth/domain/repositories/auth_repository.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';

typedef EnsureProfileCallback = Future<AccountProfile?> Function();

/// Test double for the auth repository. No Firebase SDK is touched.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? currentUser, this.nextProfile})
    : _currentUser = currentUser;

  final StreamController<AuthUser?> _authStates =
      StreamController<AuthUser?>.broadcast(sync: true);

  AuthUser? _currentUser;
  AccountProfile? nextProfile;

  /// Optional replacement for `ensureUserProfile`, useful for delayed or
  /// failed profile loads.
  EnsureProfileCallback? onEnsureProfile;

  int ensureProfileCalls = 0;
  int signOutCalls = 0;
  int updateDisplayNameCalls = 0;
  String? lastUpdatedDisplayName;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Stream<AuthUser?> get authStateChanges => _authStates.stream;

  Future<void> emitAuthState(AuthUser? user) async {
    _currentUser = user;
    _authStates.add(user);
    await Future<void>.delayed(Duration.zero);
  }

  void emitAuthError(Object error) {
    _authStates.addError(error);
  }

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(uid: 'signed-in-user', email: email);
    await emitAuthState(user);
    final profile = await ensureUserProfile();

    return AuthSession(
      user: user,
      profile: profile,
      profileSynced: profile != null,
    );
  }

  @override
  Future<AuthSession> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final user = AuthUser(
      uid: 'signed-up-user',
      email: email,
      displayName: displayName,
    );
    await emitAuthState(user);
    final profile = await ensureUserProfile();

    return AuthSession(
      user: user,
      profile: profile,
      profileSynced: profile != null,
    );
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    await emitAuthState(null);
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<AccountProfile?> ensureUserProfile() {
    ensureProfileCalls++;
    final callback = onEnsureProfile;

    if (callback != null) {
      return callback();
    }

    return Future<AccountProfile?>.value(nextProfile);
  }

  @override
  Future<AccountProfile?> updateProfileDisplayName(String displayName) async {
    updateDisplayNameCalls++;
    lastUpdatedDisplayName = displayName;

    final current = nextProfile;
    if (current == null) {
      return null;
    }

    final updated = current.copyWith(displayName: displayName);
    nextProfile = updated;
    return updated;
  }

  Future<void> dispose() => _authStates.close();
}

AuthController createAuthController(FakeAuthRepository repository) {
  return AuthController(repository: repository);
}
