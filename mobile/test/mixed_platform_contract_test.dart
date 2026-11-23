import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/models/connection_profile.dart';
import 'package:whos_the_pot/src/network/api_client.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';
import 'package:whos_the_pot/src/network/live_game_client.dart';

void main() {
  test(
      'configured clients keep versions and private subscription credentials separate',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final sockets = <WebSocket>[];
    final requests = <Map<String, dynamic>>[];
    server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      socket.listen((event) {
        final request = jsonDecode(event as String) as Map<String, dynamic>;
        requests.add(request);
        final private = request['type'] == 'subscribe_player';
        for (final version in [4, 3, 5]) {
          socket.add(jsonEncode({
            'type': private ? 'player_state' : 'table_state',
            private ? 'player' : 'table': {
              'roomCode': 'ROOM',
              'handId': 'h1',
              'actionVersion': version,
              if (private) 'playerId': request['playerId'],
              if (private)
                'holeCards': [
                  {'rank': 'ACE', 'suit': 'HEARTS'}
                ]
            }
          }));
        }
      });
    });
    final profile = ConnectionProfile.parse('http://127.0.0.1:${server.port}',
        policy: const TransportPolicy(allowDevelopmentCleartext: true));
    final table = LiveGameClient(websocketUrl: profile.websocketEndpoint);
    final player = LiveGameClient(websocketUrl: profile.websocketEndpoint);
    addTearDown(() async {
      await table.close();
      await player.close();
      for (final socket in sockets) {
        await socket.close();
      }
      await server.close(force: true);
    });
    final tableStates = table.subscribeToTable('ROOM').take(2).toList();
    final playerStates = player
        .subscribeToPlayer('ROOM', 'p1', playerToken: 'secret-token')
        .take(2)
        .toList();
    final results = await Future.wait([tableStates, playerStates])
        .timeout(const Duration(seconds: 5));
    expect(results[0].map((s) => (s as dynamic).actionVersion), [4, 5]);
    expect(results[1].map((s) => (s as dynamic).actionVersion), [4, 5]);
    expect(
        requests
            .firstWhere((r) => r['type'] == 'subscribe_table')
            .containsKey('playerToken'),
        false);
    expect(
        requests
            .firstWhere((r) => r['type'] == 'subscribe_player')['playerToken'],
        'secret-token');
    final api = ApiClient(
        baseUrl: profile.origin,
        httpClient: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer secret-token');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['actionVersion'], 5);
          expect(body['handId'], 'h1');
          expect(body.containsKey('playerToken'), false);
          return http.Response('{}', 200);
        }));
    await api.act(
        roomCode: 'ROOM',
        playerId: 'p1',
        playerToken: 'secret-token',
        handId: 'h1',
        actionVersion: 5,
        action: 'FOLD');
  });
}
