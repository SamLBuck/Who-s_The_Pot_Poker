import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/models/connection_profile.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  const policy = TransportPolicy(allowDevelopmentCleartext: true);

  test('default wiring uses five-second timeout and current build policy', () {
    final service = ConnectionService(
      repository: ConnectionProfileRepository.inMemory(),
      httpClient: MockClient((_) async => http.Response('{}', 500)),
    );

    expect(service.timeout, const Duration(seconds: 5));
    expect(
      service.transportPolicy.allowDevelopmentCleartext,
      kDebugMode,
    );
  });

  test('injected secure policy rejects cleartext before network I/O', () async {
    var requestCount = 0;
    final service = ConnectionService(
      repository: ConnectionProfileRepository.inMemory(),
      transportPolicy: const TransportPolicy.secure(),
      httpClient: MockClient((_) async {
        requestCount++;
        return http.Response('{"status":"ok"}', 200);
      }),
    );

    final result = await service.testAndSave('http://192.168.1.50:8081');

    expect(service.transportPolicy.allowDevelopmentCleartext, isFalse);
    expect(result.kind, ConnectionDiagnosticKind.invalidInput);
    expect(requestCount, 0);
  });

  test('compatible health response persists and creates configured clients',
      () async {
    final repository = ConnectionProfileRepository.inMemory();
    final service = ConnectionService(
      repository: repository,
      transportPolicy: policy,
      httpClient: MockClient((request) async {
        expect(request.url.toString(), 'http://192.168.1.50:8081/api/health');
        return http.Response('{"status":"ok"}', 200);
      }),
    );

    final result = await service.testAndSave('http://192.168.1.50:8081');

    expect(result.kind, ConnectionDiagnosticKind.connected);
    expect(service.isConfigured, isTrue);
    expect(service.createApiClient().baseUrl, 'http://192.168.1.50:8081');
    expect(
      service.createLiveGameClient().websocketUrl,
      'ws://192.168.1.50:8081/ws',
    );
    expect((await repository.load(policy: policy))?.origin,
        'http://192.168.1.50:8081');
  });

  test('timeout is actionable and does not persist', () async {
    final repository = ConnectionProfileRepository.inMemory();
    final service = ConnectionService(
      repository: repository,
      transportPolicy: policy,
      timeout: const Duration(milliseconds: 5),
      httpClient: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response('{"status":"ok"}', 200);
      }),
    );

    final result = await service.testAndSave('http://192.168.1.50:8081');

    expect(result.kind, ConnectionDiagnosticKind.unreachable);
    expect(result.retryAllowed, isTrue);
    expect(await repository.load(policy: policy), isNull);
  });

  test('malformed and incompatible responses do not persist', () async {
    final repository = ConnectionProfileRepository.inMemory();
    final service = ConnectionService(
      repository: repository,
      transportPolicy: policy,
      httpClient:
          MockClient((_) async => http.Response('{"status":"no"}', 200)),
    );

    expect(
      (await service.testAndSave('not-an-origin')).kind,
      ConnectionDiagnosticKind.invalidInput,
    );
    expect(
      (await service.testAndSave('http://192.168.1.50:8081')).kind,
      ConnectionDiagnosticKind.incompatible,
    );
    expect(await repository.load(policy: policy), isNull);
  });
}
