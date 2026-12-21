import 'dart:async';

import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'package:nutriai/features/profile/domain/repositories/profile_repository.dart';

/// In-memory profile preference store for controller and integration tests.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    UserProfile initialProfile = const UserProfile(),
    this.failLoads = false,
    this.failSaves = false,
    this.loadDelay = Duration.zero,
  }) : _profiles = <String, UserProfile>{'_default': initialProfile};

  final Map<String, UserProfile> _profiles;
  final List<String> loadedUids = <String>[];
  final List<(String, UserProfile)> saves = <(String, UserProfile)>[];

  bool failLoads;
  bool failSaves;
  Duration loadDelay;
  int loadCount = 0;
  int saveCount = 0;

  void seed(String uid, UserProfile profile) {
    _profiles[uid] = profile;
  }

  UserProfile profileFor(String uid) => _profiles[uid] ?? const UserProfile();

  @override
  Future<UserProfile> loadPreferences(String uid) async {
    loadCount += 1;
    loadedUids.add(uid);

    if (loadDelay > Duration.zero) {
      await Future<void>.delayed(loadDelay);
    }

    if (failLoads) {
      throw Exception('Failed to load preferences.');
    }

    return _profiles[uid] ?? const UserProfile();
  }

  @override
  Future<void> savePreferences(String uid, UserProfile preferences) async {
    saveCount += 1;
    saves.add((uid, preferences));

    if (failSaves) {
      throw Exception('Failed to save preferences.');
    }

    _profiles[uid] = preferences;
  }
}
