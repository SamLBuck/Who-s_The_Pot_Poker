import 'card.dart';
import 'table_state.dart' show HandResult;

class ActionOpportunity {
  const ActionOpportunity({
    required this.handId,
    required this.actionVersion,
    required this.legalActions,
    required this.amountToCall,
    this.minimumTarget,
    this.maximumTarget,
  });
  final String handId;
  final int actionVersion;
  final List<String> legalActions;
  final int amountToCall;
  final int? minimumTarget;
  final int? maximumTarget;
  factory ActionOpportunity.fromJson(Map<String, dynamic> json) =>
      ActionOpportunity(
        handId: json['handId']?.toString() ?? '',
        actionVersion: (json['actionVersion'] as num?)?.toInt() ?? 0,
        legalActions: (json['legalActions'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        amountToCall: (json['amountToCall'] as num?)?.toInt() ?? 0,
        minimumTarget: (json['minimumTarget'] as num?)?.toInt(),
        maximumTarget: (json['maximumTarget'] as num?)?.toInt(),
      );
}

class PrivatePlayerState {
  const PrivatePlayerState({
    required this.roomCode,
    required this.playerId,
    required this.handId,
    required this.actionVersion,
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
    this.actionOpportunity,
    this.result,
  });

  final String roomCode;
  final String playerId;
  final String handId;
  final int actionVersion;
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
  final ActionOpportunity? actionOpportunity;
  final HandResult? result;

  factory PrivatePlayerState.fromJson(Map<String, dynamic> json) {
    final hole = json['holeCards'];
    final community = json['communityCards'];

    return PrivatePlayerState(
      roomCode: json['roomCode']?.toString() ?? '',
      playerId: json['playerId']?.toString() ?? '',
      handId: json['handId']?.toString() ?? '',
      actionVersion: (json['actionVersion'] as num?)?.toInt() ?? 0,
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
      result:
          json['handComplete'] == true && json['result'] is Map<String, dynamic>
              ? HandResult.fromJson(json['result'] as Map<String, dynamic>)
              : null,
      actionOpportunity: json['actionOpportunity'] is Map<String, dynamic>
          ? ActionOpportunity.fromJson(
              json['actionOpportunity'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}
