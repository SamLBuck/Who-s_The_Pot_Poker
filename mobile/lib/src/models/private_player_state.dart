import 'card.dart';

class PrivatePlayerState {
  const PrivatePlayerState({
    required this.roomCode,
    required this.playerId,
    required this.holeCards,
    required this.communityCards,
    required this.street,
    required this.chips,
    required this.streetBet,
    required this.amountToCall,
    required this.folded,
    required this.acting,
    required this.pot,
    required this.handComplete,
  });

  final String roomCode;
  final String playerId;
  final List<Card> holeCards;
  final List<Card> communityCards;
  final String street;
  final int chips;
  final int streetBet;
  final int amountToCall;
  final bool folded;
  final bool acting;
  final int pot;
  final bool handComplete;

  factory PrivatePlayerState.fromJson(Map<String, dynamic> json) {
    final hole = json['holeCards'];
    final community = json['communityCards'];

    return PrivatePlayerState(
      roomCode: json['roomCode']?.toString() ?? '',
      playerId: json['playerId']?.toString() ?? '',
      holeCards: hole is List
          ? hole.whereType<Map<String, dynamic>>().map(Card.fromJson).toList()
          : const [],
      communityCards: community is List
          ? community
              .whereType<Map<String, dynamic>>()
              .map(Card.fromJson)
              .toList()
          : const [],
      street: json['street']?.toString() ?? '',
      chips: (json['chips'] as num?)?.toInt() ?? 0,
      streetBet: (json['streetBet'] as num?)?.toInt() ?? 0,
      amountToCall: (json['amountToCall'] as num?)?.toInt() ?? 0,
      folded: json['folded'] == true,
      acting: json['acting'] == true,
      pot: (json['pot'] as num?)?.toInt() ?? 0,
      handComplete: json['handComplete'] == true,
    );
  }
}
