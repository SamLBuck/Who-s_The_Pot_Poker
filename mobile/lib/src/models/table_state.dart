import 'card.dart';

class PublicPlayerGameState {
  const PublicPlayerGameState({
    required this.id,
    required this.name,
    required this.chips,
    required this.streetBet,
    required this.totalCommitted,
    required this.folded,
    required this.acting,
  });

  final String id;
  final String name;
  final int chips;
  final int streetBet;
  final int totalCommitted;
  final bool folded;
  final bool acting;

  factory PublicPlayerGameState.fromJson(Map<String, dynamic> json) {
    return PublicPlayerGameState(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Player',
      chips: (json['chips'] as num?)?.toInt() ?? 0,
      streetBet: (json['streetBet'] as num?)?.toInt() ?? 0,
      totalCommitted: (json['totalCommitted'] as num?)?.toInt() ?? 0,
      folded: json['folded'] == true,
      acting: json['acting'] == true,
    );
  }
}

class TableState {
  const TableState({
    required this.roomCode,
    required this.handId,
    required this.actionVersion,
    required this.players,
    required this.communityCards,
    required this.street,
    required this.dealerButtonPlayerId,
    required this.smallBlindPlayerId,
    required this.bigBlindPlayerId,
    required this.currentTurnPlayerId,
    required this.smallBlind,
    required this.bigBlind,
    required this.currentBet,
    required this.pot,
    required this.handComplete,
    required this.winnerPlayerId,
    required this.winnerPlayerIds,
    required this.winnerSummary,
    required this.limitation,
    this.result,
  });

  final String roomCode;
  final String handId;
  final int actionVersion;
  final List<PublicPlayerGameState> players;
  final List<Card> communityCards;
  final String street;
  final String? dealerButtonPlayerId;
  final String? smallBlindPlayerId;
  final String? bigBlindPlayerId;
  final String? currentTurnPlayerId;
  final int smallBlind;
  final int bigBlind;
  final int currentBet;
  final int pot;
  final bool handComplete;
  final String? winnerPlayerId;
  final List<String> winnerPlayerIds;
  final String? winnerSummary;
  final String? limitation;
  final HandResult? result;

  factory TableState.fromJson(Map<String, dynamic> json) {
    final players = json['players'];
    final community = json['communityCards'];
    final winners = json['winnerPlayerIds'];

    return TableState(
      roomCode: json['roomCode']?.toString() ?? '',
      handId: json['handId']?.toString() ?? '',
      actionVersion: (json['actionVersion'] as num?)?.toInt() ?? 0,
      players: players is List
          ? players
              .whereType<Map<String, dynamic>>()
              .map(PublicPlayerGameState.fromJson)
              .toList()
          : const [],
      communityCards: community is List
          ? community
              .whereType<Map<String, dynamic>>()
              .map(Card.fromJson)
              .toList()
          : const [],
      street: json['street']?.toString() ?? '',
      dealerButtonPlayerId: json['dealerButtonPlayerId']?.toString(),
      smallBlindPlayerId: json['smallBlindPlayerId']?.toString(),
      bigBlindPlayerId: json['bigBlindPlayerId']?.toString(),
      currentTurnPlayerId: json['currentTurnPlayerId']?.toString(),
      smallBlind: (json['smallBlind'] as num?)?.toInt() ?? 0,
      bigBlind: (json['bigBlind'] as num?)?.toInt() ?? 0,
      currentBet: (json['currentBet'] as num?)?.toInt() ?? 0,
      pot: (json['pot'] as num?)?.toInt() ?? 0,
      handComplete: json['handComplete'] == true,
      winnerPlayerId: json['winnerPlayerId']?.toString(),
      winnerPlayerIds: winners is List
          ? winners.map((e) => e.toString()).toList()
          : const [],
      winnerSummary: json['winnerSummary']?.toString(),
      limitation: json['limitation']?.toString(),
      result: json['result'] is Map<String, dynamic>
          ? HandResult.fromJson(json['result'] as Map<String, dynamic>)
          : null,
    );
  }
}

class HandAward {
  const HandAward({required this.playerId, required this.chips});

  final String playerId;
  final int chips;

  factory HandAward.fromJson(Map<String, dynamic> json) => HandAward(
        playerId: json['playerId']?.toString() ?? '',
        chips: (json['chips'] as num?)?.toInt() ?? 0,
      );
}

class RevealedHand {
  const RevealedHand({
    required this.playerId,
    required this.holeCards,
    required this.handDescription,
  });

  final String playerId;
  final List<Card> holeCards;
  final String handDescription;

  factory RevealedHand.fromJson(Map<String, dynamic> json) {
    final cards = json['holeCards'];
    return RevealedHand(
      playerId: json['playerId']?.toString() ?? '',
      holeCards: cards is List
          ? cards.whereType<Map<String, dynamic>>().map(Card.fromJson).toList()
          : const [],
      handDescription: json['handDescription']?.toString() ?? '',
    );
  }
}

class HandResult {
  const HandResult({
    required this.completionReason,
    required this.awards,
    required this.summary,
    required this.communityCards,
    required this.revealedHands,
  });

  final String completionReason;
  final List<HandAward> awards;
  final String summary;
  final List<Card> communityCards;
  final List<RevealedHand> revealedHands;

  factory HandResult.fromJson(Map<String, dynamic> json) {
    final awards = json['awards'];
    final community = json['communityCards'];
    final revealed = json['revealedHands'];
    return HandResult(
      completionReason: json['completionReason']?.toString() ?? '',
      awards: awards is List
          ? awards
              .whereType<Map<String, dynamic>>()
              .map(HandAward.fromJson)
              .toList()
          : const [],
      summary: json['summary']?.toString() ?? '',
      communityCards: community is List
          ? community
              .whereType<Map<String, dynamic>>()
              .map(Card.fromJson)
              .toList()
          : const [],
      revealedHands: revealed is List
          ? revealed
              .whereType<Map<String, dynamic>>()
              .map(RevealedHand.fromJson)
              .toList()
          : const [],
    );
  }
}
