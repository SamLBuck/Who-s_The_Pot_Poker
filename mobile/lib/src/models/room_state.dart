class PlayerPreview {
  const PlayerPreview({
    required this.id,
    required this.name,
    this.chips,
  });

  final String id;
  final String name;
  final int? chips;

  factory PlayerPreview.fromJson(Map<String, dynamic> json) {
    return PlayerPreview(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Player',
      chips: json['chips'] is int ? json['chips'] as int : null,
    );
  }
}

class RoomState {
  const RoomState({
    required this.code,
    required this.players,
  });

  final String code;
  final List<PlayerPreview> players;

  factory RoomState.fromJson(Map<String, dynamic> json) {
    final players = json['players'];

    return RoomState(
      code: json['code']?.toString() ?? '',
      players: players is List
          ? players
              .whereType<Map<String, dynamic>>()
              .map(PlayerPreview.fromJson)
              .toList()
          : const [],
    );
  }

  factory RoomState.fromResponse(Map<String, dynamic> payload) {
    final room = payload['room'];
    if (room is Map<String, dynamic>) {
      return RoomState.fromJson(room);
    }

    return RoomState(
      code: payload['roomCode']?.toString() ?? '',
      players: const [],
    );
  }
}
