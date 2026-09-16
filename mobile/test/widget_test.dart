import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/app.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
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
