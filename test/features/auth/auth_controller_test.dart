import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';

import '../../helpers/fake_auth_repository.dart';

void main() {
  group('AuthController session lifecycle', () {
    late FakeAuthRepository repository;
    late AuthController controller;

    setUp(() {
      repository = FakeAuthRepository();
      controller = createAuthController(repository);
      controller.onInit();
    });

    tearDown(() async {
      controller.onClose();
      await repository.dispose();
    });

    test('restores authentication and loads the Firestore profile', () async {
      const user = AuthUser(
        uid: 'user-1',
        email: 'ada@example.com',
        displayName: 'Auth Ada',
      );
      const profile = AccountProfile(
        uid: 'user-1',
        email: 'profile@example.com',
        displayName: 'Profile Ada',
      );

      repository.nextProfile = profile;
      await repository.emitAuthState(user);
      await controller.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );

      expect(controller.currentUser.value?.uid, 'user-1');
      expect(controller.currentProfile.value?.displayName, 'Profile Ada');
      expect(controller.displayName, 'Profile Ada');
      expect(controller.email, 'profile@example.com');
      expect(controller.profileSyncPending.value, isFalse);
      expect(controller.isAuthenticated, isTrue);
    });

    test(
      'keeps the auth display name when profile data is unavailable',
      () async {
        const user = AuthUser(
          uid: 'user-1',
          email: 'ada@example.com',
          displayName: 'Auth Ada',
        );
        repository.onEnsureProfile = () async => null;

        await repository.emitAuthState(user);
        await controller.waitForInitialSession(
          timeout: const Duration(seconds: 1),
        );

        expect(controller.currentProfile.value, isNull);
        expect(controller.displayName, 'Auth Ada');
        expect(controller.email, 'ada@example.com');
        expect(controller.profileSyncPending.value, isTrue);
        expect(controller.profileError.value, isNotNull);
      },
    );

    test('retry clears the pending profile state after a failure', () async {
      const user = AuthUser(uid: 'user-1', email: 'ada@example.com');
      const profile = AccountProfile(
        uid: 'user-1',
        email: 'ada@example.com',
        displayName: 'Ada',
      );
      repository.onEnsureProfile = () async => null;

      await repository.emitAuthState(user);
      await controller.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );
      expect(controller.profileSyncPending.value, isTrue);

      repository.onEnsureProfile = () async => profile;
      final synced = await controller.retryProfileSync();

      expect(synced, isTrue);
      expect(controller.currentProfile.value?.displayName, 'Ada');
      expect(controller.profileSyncPending.value, isFalse);
    });

    test('discards a stale profile result after the user changes', () async {
      const userA = AuthUser(uid: 'user-a', email: 'a@example.com');
      const userB = AuthUser(uid: 'user-b', email: 'b@example.com');
      const profileA = AccountProfile(
        uid: 'user-a',
        email: 'a@example.com',
        displayName: 'Alice',
      );
      const profileB = AccountProfile(
        uid: 'user-b',
        email: 'b@example.com',
        displayName: 'Bea',
      );

      final profileACompleter = Completer<AccountProfile?>();
      final profileBCompleter = Completer<AccountProfile?>();
      var callCount = 0;
      repository.onEnsureProfile = () {
        callCount++;
        return callCount == 1
            ? profileACompleter.future
            : profileBCompleter.future;
      };

      await repository.emitAuthState(userA);
      await repository.emitAuthState(userB);
      expect(repository.ensureProfileCalls, 2);

      profileBCompleter.complete(profileB);
      await controller.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );
      expect(controller.currentProfile.value?.uid, 'user-b');

      profileACompleter.complete(profileA);
      await Future<void>.delayed(Duration.zero);

      expect(controller.currentUser.value?.uid, 'user-b');
      expect(controller.currentProfile.value?.uid, 'user-b');
      expect(controller.currentProfile.value?.displayName, 'Bea');
    });

    test('sign-out clears all session profile state', () async {
      const user = AuthUser(uid: 'user-1', email: 'ada@example.com');
      const profile = AccountProfile(
        uid: 'user-1',
        email: 'ada@example.com',
        displayName: 'Ada',
      );
      repository.nextProfile = profile;

      await repository.emitAuthState(user);
      await controller.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );
      expect(controller.currentProfile.value, isNotNull);

      final signedOut = await controller.signOut();
      await Future<void>.delayed(Duration.zero);

      expect(signedOut, isTrue);
      expect(repository.signOutCalls, 1);
      expect(controller.currentUser.value, isNull);
      expect(controller.currentProfile.value, isNull);
      expect(controller.profileSyncPending.value, isFalse);
      expect(controller.profileError.value, isNull);
      expect(controller.isAuthenticated, isFalse);
    });

    test(
      'updates the profile display name through the account session',
      () async {
        const user = AuthUser(
          uid: 'user-1',
          email: 'ada@example.com',
          displayName: 'Ada',
        );
        const profile = AccountProfile(
          uid: 'user-1',
          email: 'ada@example.com',
          displayName: 'Ada',
        );
        repository.nextProfile = profile;

        await repository.emitAuthState(user);
        await controller.waitForInitialSession(
          timeout: const Duration(seconds: 1),
        );

        final updated = await controller.updateProfileDisplayName(
          'Ada Lovelace',
        );

        expect(updated, isTrue);
        expect(controller.currentProfile.value?.displayName, 'Ada Lovelace');
        expect(repository.lastUpdatedDisplayName, 'Ada Lovelace');
      },
    );
  });

  test(
    'auth stream errors keep a restored user and load the profile',
    () async {
      const user = AuthUser(
        uid: 'user-1',
        email: 'ada@example.com',
        displayName: 'Auth Ada',
      );
      const profile = AccountProfile(
        uid: 'user-1',
        email: 'ada@example.com',
        displayName: 'Profile Ada',
      );
      final repository = FakeAuthRepository(
        currentUser: user,
        nextProfile: profile,
      );
      final controller = createAuthController(repository);
      addTearDown(() async {
        controller.onClose();
        await repository.dispose();
      });

      controller.onInit();
      repository.emitAuthError(StateError('stream failed'));
      await controller.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.currentUser.value?.uid, 'user-1');
      expect(controller.currentProfile.value?.displayName, 'Profile Ada');
      expect(controller.sessionError.value, isNotNull);
      expect(controller.displayName, 'Profile Ada');
    },
  );
}
