import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/app.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  testWidgets(
      'saved backend survives restart, remains editable, and reset restores setup gate',
      (tester) async {
    const firstOrigin = 'http://192.168.1.50:8081';
    const replacementOrigin = 'http://192.168.1.51:9090';
    const policy = TransportPolicy(allowDevelopmentCleartext: true);
    final store = InMemoryConnectionProfileStore();
    final probedOrigins = <String>[];

    ConnectionService createService() => ConnectionService(
          repository: ConnectionProfileRepository(store: store),
          transportPolicy: policy,
          httpClient: MockClient((request) async {
            probedOrigins.add(request.url.origin);
            return http.Response('{"status":"ok"}', 200);
          }),
        );

    final initialService = createService();
    await tester.pumpWidget(
      WhosThePotApp(
        key: const ValueKey('initial-app'),
        connectionService: initialService,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('backend-origin-field')),
      firstOrigin,
    );
    await tester.tap(find.byKey(const Key('test-connection-button')));
    await tester.pumpAndSettle();
    expect(find.text('Start Table'), findsOneWidget);
    expect(probedOrigins, <String>[firstOrigin]);

    await tester.pumpWidget(const SizedBox.shrink());
    final restoredService = createService();
    await tester.pumpWidget(
      WhosThePotApp(
        key: const ValueKey('restored-app'),
        connectionService: restoredService,
      ),
    );
    await tester.pumpAndSettle();

    expect(restoredService.currentProfile?.origin, firstOrigin);
    expect(find.text('Start Table'), findsOneWidget);
    expect(probedOrigins, <String>[firstOrigin, firstOrigin]);

    await tester.tap(find.byTooltip('Connection settings'));
    await tester.pumpAndSettle();
    final originField = find.byKey(const Key('backend-origin-field'));
    expect(tester.widget<TextField>(originField).controller?.text, firstOrigin);

    await tester.enterText(originField, replacementOrigin);
    await tester.tap(find.byKey(const Key('test-connection-button')));
    await tester.pumpAndSettle();
    expect(restoredService.currentProfile?.origin, replacementOrigin);
    expect(find.text('Start Table'), findsOneWidget);
    expect(
      probedOrigins,
      <String>[firstOrigin, firstOrigin, replacementOrigin],
    );

    await tester.tap(find.byTooltip('Connection settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reset-connection-button')));
    await tester.pumpAndSettle();
    expect(restoredService.isConfigured, isFalse);
    expect(find.text('Connect to the game server'), findsOneWidget);
    expect(find.text('Start Table'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Connect to the game server'), findsOneWidget);
    expect(find.text('Start Table'), findsNothing);
    expect(find.text('Join Table'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    final resetService = createService();
    await tester.pumpWidget(
      WhosThePotApp(
        key: const ValueKey('reset-app'),
        connectionService: resetService,
      ),
    );
    await tester.pumpAndSettle();

    expect(resetService.currentProfile, isNull);
    expect(find.text('Connect to the game server'), findsOneWidget);
    expect(find.text('Start Table'), findsNothing);
    expect(find.text('Join Table'), findsNothing);
    expect(
      probedOrigins,
      <String>[firstOrigin, firstOrigin, replacementOrigin],
    );
  });

  testWidgets('successful setup opens home actions', (tester) async {
    final service = ConnectionService(
      repository: ConnectionProfileRepository.inMemory(),
      transportPolicy: const TransportPolicy(allowDevelopmentCleartext: true),
      httpClient:
          MockClient((_) async => http.Response('{"status":"ok"}', 200)),
    );
    await tester.pumpWidget(WhosThePotApp(connectionService: service));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('backend-origin-field')), 'http://10.0.2.2:8081');
    await tester.tap(find.byKey(const Key('test-connection-button')));
    await tester.pumpAndSettle();

    expect(find.text('Start Table'), findsOneWidget);
    expect(find.text('Join Table'), findsOneWidget);
    expect(find.text('Connect to the game server'), findsNothing);
  });

  testWidgets('gates home actions behind backend setup', (tester) async {
    final service = ConnectionService(
      repository: ConnectionProfileRepository.inMemory(),
      transportPolicy: const TransportPolicy(allowDevelopmentCleartext: true),
    );
    await tester.pumpWidget(WhosThePotApp(connectionService: service));
    await tester.pump();

    expect(find.text('Connect to the game server'), findsOneWidget);
    expect(find.text('Start Table'), findsNothing);
    expect(find.text('Join Table'), findsNothing);
  });
}
