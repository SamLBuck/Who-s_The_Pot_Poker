import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/connection_profile.dart';
import 'api_client.dart';
import 'connection_profile_repository.dart';
import 'live_game_client.dart';
import 'transport_policy.dart';

abstract class ConnectionSession {
  ConnectionProfile? get currentProfile;
  bool get isConfigured;

  Future<void> initialize();
  Future<ConnectionDiagnostic> testAndSave(String input);
  Future<void> reset();
  ApiClient createApiClient();
  LiveGameClient createLiveGameClient();
}

class ConnectionService implements ConnectionSession {
  ConnectionService({
    ConnectionProfileRepository? repository,
    TransportPolicy? transportPolicy,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 5),
  })  : repository = repository ?? ConnectionProfileRepository(),
        transportPolicy = transportPolicy ?? TransportPolicy.forCurrentBuild(),
        _httpClient = httpClient ?? http.Client();

  final ConnectionProfileRepository repository;
  final TransportPolicy transportPolicy;
  final http.Client _httpClient;
  final Duration timeout;

  @override
  ConnectionProfile? currentProfile;

  bool _confirmed = false;

  @override
  bool get isConfigured => currentProfile != null && _confirmed;

  @override
  Future<void> initialize() async {
    currentProfile = await repository.load(policy: transportPolicy);
    _confirmed = false;
    final saved = currentProfile;
    if (saved != null) await testAndSave(saved.origin);
  }

  @override
  Future<ConnectionDiagnostic> testAndSave(String input) async {
    late final ConnectionProfile candidate;
    try {
      candidate = ConnectionProfile.parse(input, policy: transportPolicy);
    } on FormatException catch (error) {
      return ConnectionDiagnostic(
        kind: ConnectionDiagnosticKind.invalidInput,
        message: error.message.toString(),
        retryAllowed: false,
        changeAddressRecommended: true,
      );
    }

    try {
      final response = await _httpClient.get(
        Uri.parse('${candidate.origin}/api/health'),
        headers: const {'Accept': 'application/json'},
      ).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const ConnectionDiagnostic(
          kind: ConnectionDiagnosticKind.incompatible,
          message:
              'A service responded, but it is not a compatible backend. Check the address and port.',
          retryAllowed: false,
          changeAddressRecommended: true,
        );
      }
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic> || body['status'] != 'ok') {
        return const ConnectionDiagnostic(
          kind: ConnectionDiagnosticKind.incompatible,
          message:
              'The address responded, but it is not a compatible Who\'s the Pot backend.',
          retryAllowed: false,
          changeAddressRecommended: true,
        );
      }
      final saved = candidate.validatedAt(DateTime.now().toUtc());
      await repository.saveSuccessful(saved);
      currentProfile = saved;
      _confirmed = true;
      return const ConnectionDiagnostic(
        kind: ConnectionDiagnosticKind.connected,
        message: 'Connected successfully.',
        retryAllowed: false,
        changeAddressRecommended: false,
      );
    } on FormatException {
      return const ConnectionDiagnostic(
        kind: ConnectionDiagnosticKind.incompatible,
        message:
            'The service returned an unexpected response. Check the backend address and port.',
        retryAllowed: false,
        changeAddressRecommended: true,
      );
    } on TimeoutException {
      return const ConnectionDiagnostic(
        kind: ConnectionDiagnosticKind.unreachable,
        message:
            'The connection timed out. Check Wi-Fi, the address, and the host firewall, then retry.',
        retryAllowed: true,
        changeAddressRecommended: true,
      );
    } on Object {
      return const ConnectionDiagnostic(
        kind: ConnectionDiagnosticKind.unreachable,
        message:
            'The backend could not be reached. Check Wi-Fi, the address, and the host firewall, then retry.',
        retryAllowed: true,
        changeAddressRecommended: true,
      );
    }
  }

  @override
  Future<void> reset() async {
    await repository.reset();
    currentProfile = null;
    _confirmed = false;
  }

  ConnectionProfile _requireProfile() {
    final profile = currentProfile;
    if (profile == null || !_confirmed) {
      throw StateError('A compatible backend must be configured first.');
    }
    return profile;
  }

  @override
  ApiClient createApiClient() {
    final profile = _requireProfile();
    return ApiClient(
      baseUrl: profile.origin,
      transportPolicy: transportPolicy,
    );
  }

  @override
  LiveGameClient createLiveGameClient() {
    final profile = _requireProfile();
    return LiveGameClient(
      websocketUrl: profile.websocketEndpoint,
      transportPolicy: transportPolicy,
    );
  }
}
