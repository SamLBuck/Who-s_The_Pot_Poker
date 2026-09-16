import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/features/connection/connection_setup_screen.dart';
import 'package:whos_the_pot/src/features/player/player_controller_screen.dart';
import 'package:whos_the_pot/src/features/table/table_display_screen.dart';
import 'package:whos_the_pot/src/models/room_state.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  final sizes = <Size>[
    const Size(360, 640),
    const Size(640, 360),
    const Size(800, 1280),
    const Size(1280, 800),
  ];

  for (final size in sizes) {
    for (final scale in <double>[1, 2]) {
      testWidgets('core modes fit $size at ${scale}x text', (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final service = ConnectionService(
          repository: ConnectionProfileRepository.inMemory(),
          transportPolicy:
              const TransportPolicy(allowDevelopmentCleartext: true),
          httpClient: MockClient((_) async => throw StateError('not called')),
        );
        const room = RoomState(
          code: 'ROOM',
          players: [PlayerPreview(id: 'p1', name: 'Ava', chips: 1000)],
        );
        final screens = <Widget>[
          ConnectionSetupScreen(
            connectionSession: service,
            onConnected: () {},
          ),
          const TableDisplayScreen(
            initialRoom: room,
            administratorId: 'admin',
            roomUpdates: Stream.empty(),
            tableUpdates: Stream.empty(),
          ),
          const PlayerControllerScreen(
            initialRoom: room,
            playerName: 'Ava',
            playerId: 'p1',
            roomUpdates: Stream.empty(),
            playerUpdates: Stream.empty(),
          ),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                padding: const EdgeInsets.only(top: 24, bottom: 16),
                textScaler: TextScaler.linear(scale),
              ),
              child: screen,
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
