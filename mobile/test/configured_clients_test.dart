import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/models/connection_profile.dart';
import 'package:whos_the_pot/src/network/api_client.dart';
import 'package:whos_the_pot/src/network/live_game_client.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  test('REST and WebSocket clients share one confirmed authority', () {
    final profile = ConnectionProfile.parse(
      'http://192.168.1.50:8081',
      policy: const TransportPolicy(allowDevelopmentCleartext: true),
    );

    final api = ApiClient(baseUrl: profile.origin);
    final live = LiveGameClient(websocketUrl: profile.websocketEndpoint);

    expect(Uri.parse(api.baseUrl).authority, '192.168.1.50:8081');
    expect(Uri.parse(live.websocketUrl).authority, '192.168.1.50:8081');
  });

  test('non-debug policy rejects cleartext clients before I/O', () {
    expect(
      () => ApiClient(
        baseUrl: 'http://192.168.1.50:8081',
        transportPolicy: const TransportPolicy.secure(),
      ),
      throwsFormatException,
    );
    expect(
      () => LiveGameClient(
        websocketUrl: 'ws://192.168.1.50:8081/ws',
        transportPolicy: const TransportPolicy.secure(),
      ),
      throwsFormatException,
    );
  });
}
