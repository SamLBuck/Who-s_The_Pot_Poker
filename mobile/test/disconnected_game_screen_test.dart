import 'package:whos_the_pot/src/features/table/table_display_screen.dart';
import 'package:whos_the_pot/src/models/table_state.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/features/player/player_controller_screen.dart';
import 'package:whos_the_pot/src/models/room_state.dart';
import 'package:whos_the_pot/src/models/private_player_state.dart';
import 'package:whos_the_pot/src/network/api_client.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'player_controller_screen_test.dart' as fixtures;

void main() {
  testWidgets(
      'active table retains public snapshot after stream error and completion',
      (tester) async {
    final rooms = StreamController<RoomState>();
    final tables = StreamController<TableState>();
    final connectionSession =
        ConnectionService(repository: ConnectionProfileRepository.inMemory());
    await tester.pumpWidget(MaterialApp(
        home: TableDisplayScreen(
            initialRoom: const RoomState(code: 'ROOM', players: []),
            administratorId: 'admin',
            roomUpdates: rooms.stream,
            tableUpdates: tables.stream,
            apiClient: ApiClient(baseUrl: 'https://poker.example'),
            connectionSession: connectionSession)));
    tables.add(TableState.fromJson({
      'roomCode': 'ROOM',
      'handId': 'h1',
      'actionVersion': 4,
      'pot': 345,
      'street': 'flop'
    }));
    await tester.pump();
    tables.addError(Exception('private-card-token'));
    await tester.pump();
    expect(find.textContaining('Disconnected'), findsOneWidget);
    expect(find.text('Connection settings'), findsOneWidget);
    expect(find.textContaining('private-card-token'), findsNothing);
    expect(find.text('345'), findsOneWidget);
    unawaited(tables.close());
    await tester.pump();
    rooms.add(const RoomState(code: 'ROOM', players: []));
    await tester.pump();
    expect(find.textContaining('Disconnected'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    unawaited(rooms.close());
  });

  testWidgets('closed private stream preserves cards and disables actions',
      (tester) async {
    final rooms = StreamController<RoomState>();
    final players = StreamController<PrivatePlayerState>();
    final connectionSession =
        ConnectionService(repository: ConnectionProfileRepository.inMemory());
    await tester.pumpWidget(MaterialApp(
        home: PlayerControllerScreen(
            initialRoom: const RoomState(code: 'ROOM', players: []),
            playerName: 'Ava',
            playerId: 'p1',
            roomUpdates: rooms.stream,
            playerUpdates: players.stream,
            apiClient: ApiClient(baseUrl: 'https://poker.example'),
            connectionSession: connectionSession)));
    players.add(fixtures.state());
    await tester.pump();
    unawaited(players.close());
    await tester.pump();
    expect(find.textContaining('Disconnected'), findsOneWidget);
    expect(find.text('Connection settings'), findsOneWidget);
    expect(
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Fold'))
            .onPressed,
        isNull);
    rooms.add(const RoomState(code: 'ROOM', players: []));
    await tester.pump();
    expect(find.textContaining('Disconnected'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    unawaited(rooms.close());
  });
}
