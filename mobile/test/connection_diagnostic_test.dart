import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/models/connection_profile.dart';

void main() {
  test('malformed origin is rejected before network I/O', () async {
    final service = ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        httpClient: MockClient((_) async => throw StateError('not called')));
    final result = await service.testAndSave('not a backend origin');
    expect(result.kind, ConnectionDiagnosticKind.invalidInput);
    expect(result.retryAllowed, false);
    expect(result.changeAddressRecommended, true);
  });

  test('out-of-range ports are rejected before network I/O', () async {
    var requests = 0;
    final service = ConnectionService(
      repository: ConnectionProfileRepository.inMemory(),
      httpClient: MockClient((_) async {
        requests++;
        return http.Response('{"status":"ok"}', 200);
      }),
    );

    for (final port in <int>[0, 65536]) {
      final result = await service.testAndSave('https://poker.example:$port');
      expect(result.kind, ConnectionDiagnosticKind.invalidInput);
    }
    expect(requests, 0);
  });

  test('transport failure is sanitized and retryable', () async {
    final service = ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        httpClient: MockClient((_) async => throw Exception('private-token')));
    final result = await service.testAndSave('https://poker.example');
    expect(result.kind, ConnectionDiagnosticKind.unreachable);
    expect(result.retryAllowed, true);
    expect(result.message, isNot(contains('private-token')));
  });

  test('timeout is classified as unreachable and retryable', () async {
    final service = ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        timeout: const Duration(milliseconds: 1),
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return http.Response('{"status":"ok"}', 200);
        }));
    final result = await service.testAndSave('https://poker.example');
    expect(result.kind, ConnectionDiagnosticKind.unreachable);
    expect(result.retryAllowed, true);
    expect(result.message, contains('timed out'));
  });

  test('non-success health response is incompatible and sanitized', () async {
    final service = ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        httpClient:
            MockClient((_) async => http.Response('private-card-token', 503)));
    final result = await service.testAndSave('https://poker.example');
    expect(result.kind, ConnectionDiagnosticKind.incompatible);
    expect(result.message, isNot(contains('private-card-token')));
  });
  test('saved address is editable but not configured when startup probe fails',
      () async {
    final repo = ConnectionProfileRepository.inMemory();
    final first = ConnectionService(
        repository: repo,
        httpClient:
            MockClient((_) async => http.Response('{"status":"ok"}', 200)));
    await first.testAndSave('https://poker.example');
    final restarted = ConnectionService(
        repository: repo,
        httpClient: MockClient((_) async => throw Exception('offline')));
    await restarted.initialize();
    expect(restarted.currentProfile?.origin, 'https://poker.example');
    expect(restarted.isConfigured, false);
    expect(restarted.createApiClient, throwsStateError);
  });

  test('malformed health body is incompatible and never disclosed', () async {
    final service = ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        httpClient:
            MockClient((_) async => http.Response('secret-card-token', 200)));
    final result = await service.testAndSave('https://poker.example');
    expect(result.kind, ConnectionDiagnosticKind.incompatible);
    expect(result.message, isNot(contains('secret-card-token')));
  });

  test('well-formed response from another service is incompatible', () async {
    final service = ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        httpClient: MockClient(
            (_) async => http.Response('{"status":"different"}', 200)));
    final result = await service.testAndSave('https://poker.example');
    expect(result.kind, ConnectionDiagnosticKind.incompatible);
    expect(result.retryAllowed, false);
    expect(result.changeAddressRecommended, true);
  });
}
