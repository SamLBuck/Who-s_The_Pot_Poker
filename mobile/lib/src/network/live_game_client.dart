import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/private_player_state.dart';
import '../models/room_state.dart';
import '../models/table_state.dart';

class LiveGameClient {
  LiveGameClient({this.websocketUrl = 'ws://localhost:8081/ws'});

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
            decoded['message']?.toString() ?? 'Room connection failed.',
          );
        default:
          return const Stream<RoomState>.empty();
      }
    });
  }

  Stream<TableState> subscribeToTable(String roomCode) {
    String? latestHandId;
    var latestVersion = -1;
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
            if (state.handId == latestHandId && state.actionVersion < latestVersion) {
              return const Stream<TableState>.empty();
            }
            latestHandId = state.handId;
            latestVersion = state.actionVersion;
            return Stream.value(state);
          }
          throw const RoomSocketException(
              'Table update was missing table data.');
        case 'error':
          throw RoomSocketException(
            decoded['message']?.toString() ?? 'Table connection failed.',
          );
        default:
          return const Stream<TableState>.empty();
      }
    });
  }

  Stream<PrivatePlayerState> subscribeToPlayer(
      String roomCode, String playerId) {
    String? latestHandId;
    var latestVersion = -1;
    unawaited(close());
    _channel = WebSocketChannel.connect(Uri.parse(websocketUrl));
    _channel!.sink.add(jsonEncode({
      'type': 'subscribe_player',
      'roomCode': roomCode,
      'playerId': playerId,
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
            if (state.handId == latestHandId && state.actionVersion < latestVersion) {
              return const Stream<PrivatePlayerState>.empty();
            }
            latestHandId = state.handId;
            latestVersion = state.actionVersion;
            return Stream.value(state);
          }
          throw const RoomSocketException(
              'Player update was missing player data.');
        case 'error':
          throw RoomSocketException(
            decoded['message']?.toString() ?? 'Player connection failed.',
          );
        default:
          return const Stream<PrivatePlayerState>.empty();
      }
    });
  }

  Future<void> close() async {
    await _channel?.sink.close();
    _channel = null;
  }
}

class RoomSocketException implements Exception {
  const RoomSocketException(this.message);

  final String message;

  @override
  String toString() => message;
}
