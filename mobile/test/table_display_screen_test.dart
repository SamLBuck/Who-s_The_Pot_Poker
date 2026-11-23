import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/features/table/table_display_screen.dart';
import 'package:whos_the_pot/src/models/card.dart' as model;
import 'package:whos_the_pot/src/models/room_state.dart';
import 'package:whos_the_pot/src/models/table_state.dart';

void main() {
  testWidgets('renders board, turn, pot, positions, and completed result',
      (tester) async {
    final table = TableState(
      roomCode: 'ROOM',
      handId: 'hand-1',
      actionVersion: 7,
      players: const [
        PublicPlayerGameState(
            id: 'p1',
            name: 'Ava',
            chips: 1015,
            streetBet: 0,
            totalCommitted: 15,
            folded: false,
            acting: false),
        PublicPlayerGameState(
            id: 'p2',
            name: 'Ben',
            chips: 985,
            streetBet: 0,
            totalCommitted: 15,
            folded: true,
            acting: false),
      ],
      communityCards: const [
        model.Card(rank: 'ACE', suit: 'HEARTS'),
        model.Card(rank: 'KING', suit: 'SPADES'),
        model.Card(rank: 'QUEEN', suit: 'DIAMONDS'),
      ],
      street: 'flop',
      dealerButtonPlayerId: 'p1',
      smallBlindPlayerId: 'p1',
      bigBlindPlayerId: 'p2',
      currentTurnPlayerId: null,
      smallBlind: 5,
      bigBlind: 10,
      currentBet: 0,
      pot: 0,
      handComplete: true,
      winnerPlayerId: 'p1',
      winnerPlayerIds: const ['p1'],
      winnerSummary: 'Ava wins 30 chips with one pair.',
      limitation: null,
      result: const HandResult(
        completionReason: 'SHOWDOWN',
        awards: [HandAward(playerId: 'p1', chips: 30)],
        summary: 'Ava wins 30 chips with one pair.',
        communityCards: [],
        revealedHands: [
          RevealedHand(
            playerId: 'p1',
            holeCards: [
              model.Card(rank: 'ACE', suit: 'HEARTS'),
              model.Card(rank: 'ACE', suit: 'CLUBS'),
            ],
            handDescription: 'one pair',
          ),
        ],
      ),
    );
    await tester.pumpWidget(MaterialApp(
        home: TableDisplayScreen(
      initialRoom: const RoomState(code: 'ROOM', players: []),
      administratorId: 'admin',
      roomUpdates: StreamController<Never>().stream,
      tableUpdates: liveValue(table),
    )));
    await tester.pump();

    expect(find.text('FLOP'), findsOneWidget);
    expect(find.text('0'), findsWidgets);
    expect(find.text('A♥'), findsOneWidget);
    expect(find.text('K♠'), findsOneWidget);
    expect(find.text('Ava wins 30 chips with one pair.'), findsOneWidget);
    expect(find.text('Ava: +30 chips'), findsOneWidget);
    expect(find.textContaining('A♥ A♣ — one pair'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('role-Dealer')),
      200,
      scrollable: find.byType(Scrollable),
    );
    expect(find.byKey(const Key('role-Dealer')), findsOneWidget);
    expect(find.byKey(const Key('role-Small Blind')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('role-Big Blind')),
      200,
      scrollable: find.byType(Scrollable),
    );
    expect(find.byKey(const Key('role-Big Blind')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Start Next Hand'),
      300,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Start Next Hand'), findsOneWidget);
    expect(find.textContaining('hole'), findsNothing);
  });

  testWidgets('prioritizes the pot, board, and current actor at a distance',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final table = TableState(
      roomCode: 'ROOM',
      handId: 'hand-2',
      actionVersion: 3,
      players: const [
        PublicPlayerGameState(
          id: 'p1',
          name: 'Ava',
          chips: 985,
          streetBet: 5,
          totalCommitted: 5,
          folded: false,
          acting: true,
        ),
        PublicPlayerGameState(
          id: 'p2',
          name: 'Ben',
          chips: 990,
          streetBet: 10,
          totalCommitted: 10,
          folded: false,
          acting: false,
        ),
      ],
      communityCards: const [
        model.Card(rank: 'ACE', suit: 'HEARTS'),
        model.Card(rank: 'TEN', suit: 'CLUBS'),
        model.Card(rank: 'SEVEN', suit: 'SPADES'),
      ],
      street: 'flop',
      dealerButtonPlayerId: 'p1',
      smallBlindPlayerId: 'p1',
      bigBlindPlayerId: 'p2',
      currentTurnPlayerId: 'p1',
      smallBlind: 5,
      bigBlind: 10,
      currentBet: 10,
      pot: 15,
      handComplete: false,
      winnerPlayerId: null,
      winnerPlayerIds: const [],
      winnerSummary: null,
      limitation: null,
    );

    await tester.pumpWidget(MaterialApp(
      home: TableDisplayScreen(
        initialRoom: const RoomState(code: 'ROOM', players: []),
        administratorId: 'admin',
        roomUpdates: StreamController<Never>().stream,
        tableUpdates: liveValue(table),
      ),
    ));
    await tester.pump();

    expect(find.text('POT'), findsOneWidget);
    expect(find.text('TURN'), findsOneWidget);
    expect(find.text('Acting'), findsNothing);
    expect(find.text('985 chips  •  5 committed'), findsOneWidget);
    expect(find.textContaining('Bet 5'), findsNothing);
    expect(find.byKey(const Key('role-Dealer')), findsOneWidget);
    expect(find.byKey(const Key('role-Small Blind')), findsOneWidget);

    expect(tester.getSize(find.byKey(const Key('board-card-0'))),
        const Size(88, 118));
    expect(tester.takeException(), isNull);
  });
}

Stream<T> liveValue<T>(T value) => (StreamController<T>()..add(value)).stream;
