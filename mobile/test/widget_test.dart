import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/app.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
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
