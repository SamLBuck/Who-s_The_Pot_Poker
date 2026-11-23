import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/features/player/player_controller_screen.dart';
import 'package:whos_the_pot/src/models/card.dart' as model;
import 'package:whos_the_pot/src/models/private_player_state.dart';
import 'package:whos_the_pot/src/models/room_state.dart';
import 'package:whos_the_pot/src/network/api_client.dart';

void main() {
  const room = RoomState(
      code: 'ROOM',
      players: [PlayerPreview(id: 'p1', name: 'Ava', chips: 1000)]);

  testWidgets(
      'completed hand shows server result rather than initial waiting copy',
      (tester) async {
    final completed = PrivatePlayerState.fromJson({
      'roomCode': 'ROOM',
      'playerId': 'p1',
      'handId': 'h1',
      'actionVersion': 8,
      'handComplete': true,
      'result': {
        'completionReason': 'FOLD_WIN',
        'summary': 'Ben wins 20 chips.',
        'awards': [
          {'playerId': 'p2', 'chips': 20}
        ],
        'revealedHands': []
      },
    });
    await tester.pumpWidget(MaterialApp(
        home: PlayerControllerScreen(
      initialRoom: room,
      playerName: 'Ava',
      playerId: 'p1',
      roomUpdates: StreamController<Never>().stream,
      playerUpdates: liveValue(completed),
    )));
    await tester.pump();
    expect(find.text('Ben wins 20 chips.'), findsOneWidget);
    expect(find.textContaining('Waiting for the host to start the table'),
        findsNothing);
  });

  testWidgets('shows only offered legal controls and wager bounds',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: PlayerControllerScreen(
      initialRoom: room,
      playerName: 'Ava',
      playerId: 'p1',
      roomUpdates: StreamController<Never>().stream,
      playerUpdates: liveValue(state()),
    )));
    await tester.pump();
    expect(find.text('A♥'), findsOneWidget);
    expect(find.text('Fold'), findsOneWidget);
    expect(find.text('Call 10'), findsOneWidget);
    expect(find.text('Raise'), findsOneWidget);
    await tester.tap(find.text('Raise'));
    await tester.pumpAndSettle();
    expect(find.text('Raise to'), findsOneWidget);
    expect(find.text('20-989'), findsOneWidget);
  });

  testWidgets(
      'disables stale controls after submission and shows structured rejection',
      (tester) async {
    final client = ApiClient(
        baseUrl: 'http://localhost:8081',
        httpClient: MockClient((request) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return http.Response(
              jsonEncode(
                  {'code': 'STALE_ACTION', 'message': 'Action is stale'}),
              409);
        }));
    await tester.pumpWidget(MaterialApp(
        home: PlayerControllerScreen(
      initialRoom: room,
      playerName: 'Ava',
      playerId: 'p1',
      apiClient: client,
      roomUpdates: StreamController<Never>().stream,
      playerUpdates: liveValue(state()),
    )));
    await tester.pump();
    await tester.tap(find.text('Fold'));
    await tester.pump();
    expect(
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Fold'))
            .onPressed,
        isNull);
    await tester.pumpAndSettle();
    expect(find.textContaining('STALE_ACTION'), findsOneWidget);
  });

  testWidgets('submits raise when the big blind may check or raise',
      (tester) async {
    Map<String, dynamic>? submitted;
    final client = ApiClient(
        baseUrl: 'http://localhost:8081',
        httpClient: MockClient((request) async {
          submitted = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
              jsonEncode({
                'roomCode': 'ROOM',
                'handId': 'hand-1',
                'acceptedActionVersion': 4,
                'action': 'RAISE',
              }),
              200);
        }));
    await tester.pumpWidget(MaterialApp(
        home: PlayerControllerScreen(
      initialRoom: room,
      playerName: 'Ava',
      playerId: 'p1',
      apiClient: client,
      roomUpdates: StreamController<Never>().stream,
      playerUpdates: liveValue(checkOrRaiseState()),
    )));
    await tester.pump();

    expect(find.text('YOUR TURN'), findsOneWidget);
    expect(find.text('Check'), findsOneWidget);
    expect(find.text('Raise'), findsOneWidget);
    expect(find.text('Bet'), findsNothing);
    await tester.tap(find.text('Raise'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '20');
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(submitted?['action'], 'RAISE');
    expect(submitted?['amount'], 20);
  });

  testWidgets('keeps the waiting state visually secondary', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: PlayerControllerScreen(
      initialRoom: room,
      playerName: 'Ava',
      playerId: 'p1',
      roomUpdates: StreamController<Never>().stream,
      playerUpdates: liveValue(waitingState()),
    )));
    await tester.pump();

    expect(find.text('YOUR TURN'), findsNothing);
    expect(find.text('Your action'), findsOneWidget);
    expect(find.text('Waiting for your turn.'), findsOneWidget);
  });
}

PrivatePlayerState state() => const PrivatePlayerState(
      roomCode: 'ROOM',
      playerId: 'p1',
      handId: 'hand-1',
      actionVersion: 4,
      holeCards: [
        model.Card(rank: 'ACE', suit: 'HEARTS'),
        model.Card(rank: 'KING', suit: 'SPADES')
      ],
      communityCards: [],
      street: 'preflop',
      chips: 990,
      streetBet: 0,
      amountToCall: 10,
      folded: false,
      acting: true,
      pot: 15,
      handComplete: false,
      actionOpportunity: ActionOpportunity(
        handId: 'hand-1',
        actionVersion: 4,
        legalActions: ['FOLD', 'CALL', 'RAISE'],
        amountToCall: 10,
        minimumTarget: 20,
        maximumTarget: 989,
      ),
    );

PrivatePlayerState checkOrRaiseState() => const PrivatePlayerState(
      roomCode: 'ROOM',
      playerId: 'p1',
      handId: 'hand-1',
      actionVersion: 4,
      holeCards: [
        model.Card(rank: 'ACE', suit: 'HEARTS'),
        model.Card(rank: 'KING', suit: 'SPADES')
      ],
      communityCards: [],
      street: 'preflop',
      chips: 990,
      streetBet: 10,
      amountToCall: 0,
      folded: false,
      acting: true,
      pot: 20,
      handComplete: false,
      actionOpportunity: ActionOpportunity(
        handId: 'hand-1',
        actionVersion: 4,
        legalActions: ['FOLD', 'CHECK', 'RAISE'],
        amountToCall: 0,
        minimumTarget: 20,
        maximumTarget: 999,
      ),
    );

PrivatePlayerState waitingState() => const PrivatePlayerState(
      roomCode: 'ROOM',
      playerId: 'p1',
      handId: 'hand-1',
      actionVersion: 4,
      holeCards: [
        model.Card(rank: 'ACE', suit: 'HEARTS'),
        model.Card(rank: 'KING', suit: 'SPADES')
      ],
      communityCards: [],
      street: 'preflop',
      chips: 990,
      streetBet: 10,
      amountToCall: 0,
      folded: false,
      acting: false,
      pot: 20,
      handComplete: false,
      actionOpportunity: null,
    );

Stream<T> liveValue<T>(T value) => (StreamController<T>()..add(value)).stream;
