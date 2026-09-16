import 'package:shared_preferences/shared_preferences.dart';

import '../models/connection_profile.dart';
import 'transport_policy.dart';

abstract class ConnectionProfileStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class SharedPreferencesProfileStore implements ConnectionProfileStore {
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String key, String value) async {
    await (await SharedPreferences.getInstance()).setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await (await SharedPreferences.getInstance()).remove(key);
  }
}

class InMemoryConnectionProfileStore implements ConnectionProfileStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> remove(String key) async => _values.remove(key);
}

class ConnectionProfileRepository {
  ConnectionProfileRepository({ConnectionProfileStore? store})
      : _store = store ?? SharedPreferencesProfileStore();

  ConnectionProfileRepository.inMemory()
      : _store = InMemoryConnectionProfileStore();

  static const _originKey = 'backend_origin';
  static const _validatedAtKey = 'backend_validated_at';

  final ConnectionProfileStore _store;

  Future<ConnectionProfile?> load({required TransportPolicy policy}) async {
    final origin = await _store.read(_originKey);
    if (origin == null) {
      return null;
    }
    final timestamp = await _store.read(_validatedAtKey);
    try {
      return ConnectionProfile.parse(
        origin,
        policy: policy,
        lastValidatedAt:
            timestamp == null ? null : DateTime.tryParse(timestamp),
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> saveSuccessful(ConnectionProfile profile) async {
    await _store.write(_originKey, profile.origin);
    await _store.write(
      _validatedAtKey,
      (profile.lastValidatedAt ?? DateTime.now().toUtc()).toIso8601String(),
    );
  }

  Future<void> reset() async {
    await _store.remove(_originKey);
    await _store.remove(_validatedAtKey);
  }
}
