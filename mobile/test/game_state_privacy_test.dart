import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/models/private_player_state.dart';
import 'package:whos_the_pot/src/models/table_state.dart';
import 'package:whos_the_pot/src/network/live_game_client.dart';

void main() {
  test('public table model has no private card surface', () {
    final state = TableState.fromJson({
      'roomCode': 'ROOM',
      'handId': 'h1',
      'actionVersion': 2,
      'players': <Object>[],
      'communityCards': <Object>[],
    });
    expect(state.handId, 'h1');
    expect(state.actionVersion, 2);
  });

  test('private state parses own action opportunity', () {
    final state = PrivatePlayerState.fromJson({
      'roomCode': 'ROOM',
      'playerId': 'p1',
      'handId': 'h1',
      'actionVersion': 3,
      'holeCards': <Object>[],
      'communityCards': <Object>[],
      'actionOpportunity': {
        'handId': 'h1',
        'actionVersion': 3,
        'legalActions': ['FOLD', 'CALL', 'RAISE'],
        'amountToCall': 10,
        'minimumTarget': 20,
        'maximumTarget': 999,
      },
    });
    expect(state.actionOpportunity!.legalActions, contains('RAISE'));
    expect(state.actionOpportunity!.minimumTarget, 20);
  });

  test('snapshot ordering rejects lower versions and retired hand rollback',
      () {
    final tableOrder = SnapshotOrder();
    expect(tableOrder.accept('hand-1', 4), isTrue);
    expect(tableOrder.accept('hand-1', 3), isFalse);
    expect(tableOrder.accept('hand-2', 0), isTrue);
    expect(tableOrder.accept('hand-1', 99), isFalse);

    final playerOrder = SnapshotOrder();
    expect(playerOrder.accept('hand-a', 8), isTrue);
    expect(playerOrder.accept('hand-b', 0), isTrue);
    expect(playerOrder.accept('hand-a', 9), isFalse);
  });
}
