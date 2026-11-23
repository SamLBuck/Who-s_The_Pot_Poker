import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/features/connection/connection_setup_screen.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  testWidgets(
      'network failure offers retry and editable origin without raw data',
      (tester) async {
    var calls = 0;
    final service = ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        httpClient: MockClient((_) async {
          if (calls++ == 0) throw Exception('private-card-token');
          return http.Response('{"status":"ok"}', 200);
        }));
    var connected = false;
    await tester.pumpWidget(MaterialApp(
        home: ConnectionSetupScreen(
            connectionSession: service, onConnected: () => connected = true)));
    await tester.enterText(
        find.byKey(const Key('backend-origin-field')), 'https://poker.example');
    await tester.tap(find.byKey(const Key('test-connection-button')));
    await tester.pumpAndSettle();
    expect(find.text('Retry connection'), findsOneWidget);
    expect(find.textContaining('private-card-token'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, true);
    await tester.tap(find.text('Retry connection'));
    await tester.pumpAndSettle();
    expect(connected, true);
  });

  ConnectionService serviceWith(http.Client client) => ConnectionService(
        repository: ConnectionProfileRepository.inMemory(),
        transportPolicy: const TransportPolicy(allowDevelopmentCleartext: true),
        httpClient: client,
      );

  testWidgets('validates, tests, saves, and continues', (tester) async {
    final service = serviceWith(MockClient(
      (_) async => http.Response('{"status":"ok"}', 200),
    ));
    var connected = false;
    await tester.pumpWidget(MaterialApp(
      home: ConnectionSetupScreen(
        connectionSession: service,
        onConnected: () => connected = true,
      ),
    ));

    await tester.enterText(
      find.byKey(const Key('backend-origin-field')),
      'http://192.168.1.50:8081',
    );
    await tester.tap(find.byKey(const Key('test-connection-button')));
    await tester.pumpAndSettle();

    expect(connected, isTrue);
    expect(service.currentProfile?.origin, 'http://192.168.1.50:8081');
    expect(find.text('Connected successfully.'), findsOneWidget);
    expect(find.byKey(const Key('reset-connection-button')), findsOneWidget);
  });

  testWidgets('shows validation and loopback guidance without raw exception',
      (tester) async {
    final service = serviceWith(MockClient(
      (_) async => http.Response('private-body', 500),
    ));
    await tester.pumpWidget(MaterialApp(
      home: ConnectionSetupScreen(
        connectionSession: service,
        onConnected: () {},
      ),
    ));

    await tester.enterText(
      find.byKey(const Key('backend-origin-field')),
      'http://localhost:8081',
    );
    await tester.pump();
    expect(find.byKey(const Key('loopback-guidance')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('backend-origin-field')),
      'wrong',
    );
    await tester.tap(find.byKey(const Key('test-connection-button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('complete address'), findsOneWidget);
    expect(find.textContaining('private-body'), findsNothing);
  });

  for (final address in <String>[
    'http://[::1]:8081',
    'http://127.0.0.2:8081',
  ]) {
    testWidgets('shows physical-device guidance for loopback origin $address',
        (tester) async {
      final service = serviceWith(MockClient(
        (_) async => http.Response('{"status":"ok"}', 200),
      ));
      await tester.pumpWidget(MaterialApp(
        home: ConnectionSetupScreen(
          connectionSession: service,
          onConnected: () {},
        ),
      ));

      await tester.enterText(
        find.byKey(const Key('backend-origin-field')),
        address,
      );
      await tester.pump();

      expect(find.byKey(const Key('loopback-guidance')), findsOneWidget);
    });
  }

  testWidgets('does not flag a non-loopback hostname containing localhost',
      (tester) async {
    final service = serviceWith(MockClient(
      (_) async => http.Response('{"status":"ok"}', 200),
    ));
    await tester.pumpWidget(MaterialApp(
      home: ConnectionSetupScreen(
        connectionSession: service,
        onConnected: () {},
      ),
    ));

    await tester.enterText(
      find.byKey(const Key('backend-origin-field')),
      'https://notlocalhost.example',
    );
    await tester.pump();

    expect(find.byKey(const Key('loopback-guidance')), findsNothing);
  });
}
