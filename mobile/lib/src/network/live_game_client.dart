import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/private_player_state.dart';
import '../models/room_state.dart';
import '../models/table_state.dart';
import 'transport_policy.dart';

class LiveGameClient {
  LiveGameClient({
    required this.websocketUrl,
    TransportPolicy? transportPolicy,
  }) {
    final uri = Uri.parse(websocketUrl);
    if (!(transportPolicy ?? TransportPolicy.forCurrentBuild())
        .allowsSocket(uri)) {
      throw const FormatException(
        'This build requires secure WebSocket transport.',
      );
    }
  }

  final String websocketUrl;
  WebSocketChannel? _channel;

  Stream<RoomState> subscribeToRoom(String roomCode) {
    unawaited(close());
    _channel = WebSocketChannel.connect(Uri.parse(websocketUrl));
    _channel!.sink.add(jsonEncode({
      'type': 'subscribe_room',
      'roomCode': roomCode,
    }));

    return _channel!.stream.asyncExpand((event) {
      final decoded = jsonDecode(event.toString());
      if (decoded is! Map<String, dynamic>) {
        return const Stream<RoomState>.empty();
      }

      switch (decoded['type']) {
        case 'room_state':
          final room = decoded['room'];
          if (room is Map<String, dynamic>) {
            return Stream.value(RoomState.fromJson(room));
          }
          throw const RoomSocketException('Room update was missing room data.');
        case 'error':
          throw RoomSocketException(
            'Live connection failed. Check connection settings.',
          );
        default:
          return const Stream<RoomState>.empty();
      }
    });
  }

  Stream<TableState> subscribeToTable(String roomCode) {
    final order = SnapshotOrder();
    unawaited(close());
    _channel = WebSocketChannel.connect(Uri.parse(websocketUrl));
    _channel!.sink.add(jsonEncode({
      'type': 'subscribe_table',
      'roomCode': roomCode,
    }));

    return _channel!.stream.asyncExpand((event) {
      final decoded = jsonDecode(event.toString());
      if (decoded is! Map<String, dynamic>) {
        return const Stream<TableState>.empty();
      }

      switch (decoded['type']) {
        case 'table_state':
          final table = decoded['table'];
          if (table is Map<String, dynamic>) {
            final state = TableState.fromJson(table);
            if (!order.accept(state.handId, state.actionVersion)) {
              return const Stream<TableState>.empty();
            }
            return Stream.value(state);
          }
          throw const RoomSocketException(
              'Table update was missing table data.');
        case 'error':
          throw RoomSocketException(
            'Live connection failed. Check connection settings.',
          );
        default:
          return const Stream<TableState>.empty();
      }
    });
  }

  Stream<PrivatePlayerState> subscribeToPlayer(String roomCode, String playerId,
      {String playerToken = ''}) {
    final order = SnapshotOrder();
    unawaited(close());
    _channel = WebSocketChannel.connect(Uri.parse(websocketUrl));
    _channel!.sink.add(jsonEncode({
      'type': 'subscribe_player',
      'roomCode': roomCode,
      'playerId': playerId,
      'playerToken': playerToken,
    }));

    return _channel!.stream.asyncExpand((event) {
      final decoded = jsonDecode(event.toString());
      if (decoded is! Map<String, dynamic>) {
        return const Stream<PrivatePlayerState>.empty();
      }

      switch (decoded['type']) {
        case 'player_state':
          final player = decoded['player'];
          if (player is Map<String, dynamic>) {
            final state = PrivatePlayerState.fromJson(player);
            if (!order.accept(state.handId, state.actionVersion)) {
              return const Stream<PrivatePlayerState>.empty();
            }
            return Stream.value(state);
          }
          throw const RoomSocketException(
              'Player update was missing player data.');
        case 'error':
          throw RoomSocketException(
            'Live connection failed. Check connection settings.',
          );
        default:
          return const Stream<PrivatePlayerState>.empty();
      }
    });
  }

  Future<void> close() async {
    final channel = _channel;
    _channel = null;
    await channel?.sink.close();
  }
}

class SnapshotOrder {
  String? _currentHandId;
  int _latestVersion = -1;
  final Set<String> _retiredHandIds = <String>{};

  bool accept(String handId, int actionVersion) {
    if (_retiredHandIds.contains(handId)) {
      return false;
    }
    if (_currentHandId == null) {
      _currentHandId = handId;
      _latestVersion = actionVersion;
      return true;
    }
    if (handId == _currentHandId) {
      if (actionVersion < _latestVersion) {
        return false;
      }
      _latestVersion = actionVersion;
      return true;
    }
    _retiredHandIds.add(_currentHandId!);
    _currentHandId = handId;
    _latestVersion = actionVersion;
    return true;
  }
}

class RoomSocketException implements Exception {
  const RoomSocketException(this.message);

  final String message;

  @override
  String toString() => message;
}
