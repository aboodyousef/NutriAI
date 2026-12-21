import 'dart:convert';

import 'package:hive_ce/hive.dart';

/// Cache for USDA search results and food details.
abstract interface class FoodReferenceCache {
  Future<Map<String, dynamic>?> read(String key);

  Future<void> write(
    String key,
    Map<String, dynamic> value, {
    required Duration ttl,
  });
}

class _CacheEntry {
  const _CacheEntry({required this.value, required this.expiresAt});

  final Map<String, dynamic> value;
  final DateTime expiresAt;
}

/// Testable in-memory cache with per-entry expiry.
class InMemoryFoodReferenceCache implements FoodReferenceCache {
  InMemoryFoodReferenceCache({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, _CacheEntry> _entries = <String, _CacheEntry>{};

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final entry = _entries[key];
    if (entry == null) {
      return null;
    }

    if (!_clock().isBefore(entry.expiresAt)) {
      _entries.remove(key);
      return null;
    }

    return _copy(entry.value);
  }

  @override
  Future<void> write(
    String key,
    Map<String, dynamic> value, {
    required Duration ttl,
  }) async {
    if (ttl <= Duration.zero) {
      return;
    }

    _entries[key] = _CacheEntry(
      value: _copy(value),
      expiresAt: _clock().add(ttl),
    );
  }

  Map<String, dynamic> _copy(Map<String, dynamic> value) {
    return jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
  }
}

/// Hive-backed cache that falls back to memory when local storage is not open.
///
/// Entries are stored as JSON strings so Hive never has to serialize domain
/// objects. Cache failures are swallowed: reference data must still work when
/// local persistence is unavailable.
class HiveFoodReferenceCache implements FoodReferenceCache {
  HiveFoodReferenceCache({
    DateTime Function()? clock,
    Future<Box<dynamic>> Function()? openBox,
  }) : _clock = clock ?? DateTime.now,
       _openBox = openBox ?? (() => Hive.openBox<dynamic>(boxName)),
       _fallback = InMemoryFoodReferenceCache(clock: clock);

  static const String boxName = 'food_reference_cache';

  final DateTime Function() _clock;
  final Future<Box<dynamic>> Function() _openBox;
  final InMemoryFoodReferenceCache _fallback;

  Future<Box<dynamic>?>? _boxFuture;

  Future<Box<dynamic>?> _box() {
    return _boxFuture ??= _open();
  }

  Future<Box<dynamic>?> _open() async {
    try {
      return await _openBox();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final box = await _box();
    if (box == null) {
      return _fallback.read(key);
    }

    try {
      final raw = box.get(key);
      if (raw is! Map) {
        return _fallback.read(key);
      }

      final expiresAt = raw['expiresAt'];
      final encoded = raw['value'];
      if (expiresAt is! int || encoded is! String) {
        return _fallback.read(key);
      }

      if (_clock().millisecondsSinceEpoch >= expiresAt) {
        await box.delete(key);
        return _fallback.read(key);
      }

      final decoded = jsonDecode(encoded);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      return _fallback.read(key);
    }

    return _fallback.read(key);
  }

  @override
  Future<void> write(
    String key,
    Map<String, dynamic> value, {
    required Duration ttl,
  }) async {
    await _fallback.write(key, value, ttl: ttl);
    if (ttl <= Duration.zero) {
      return;
    }

    final box = await _box();
    if (box == null) {
      return;
    }

    try {
      await box.put(key, <String, Object?>{
        'expiresAt': _clock().add(ttl).millisecondsSinceEpoch,
        'value': jsonEncode(value),
      });
    } catch (_) {
      // Memory fallback already contains the value.
    }
  }
}
