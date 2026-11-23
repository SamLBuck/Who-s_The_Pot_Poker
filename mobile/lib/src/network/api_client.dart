import 'dart:convert';

import 'package:http/http.dart' as http;

import 'transport_policy.dart';

class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    TransportPolicy? transportPolicy,
  }) : _httpClient = httpClient ?? http.Client() {
    final uri = Uri.parse(baseUrl);
    if (!(transportPolicy ?? TransportPolicy.forCurrentBuild()).allows(uri)) {
      throw const FormatException('This build requires HTTPS API transport.');
    }
  }

  final http.Client _httpClient;
  final String baseUrl;

  Future<Map<String, dynamic>> createRoom() async {
    final response = await _httpClient
        .post(
          Uri.parse('$baseUrl/api/rooms'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'hostName': 'Table administrator'}),
        )
        .timeout(const Duration(seconds: 10));
    return _decode(response);
  }

  Future<Map<String, dynamic>> joinRoom(
      String roomCode, String playerName) async {
    final response = await _httpClient
        .post(
          Uri.parse('$baseUrl/api/rooms/join'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'roomCode': roomCode, 'playerName': playerName}),
        )
        .timeout(const Duration(seconds: 10));
    return _decode(response);
  }

  Future<Map<String, dynamic>> startHand(
      String roomCode, String administratorId) async {
    final response = await _httpClient
        .post(
          Uri.parse('$baseUrl/api/rooms/$roomCode/hand/start'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'administratorId': administratorId}),
        )
        .timeout(const Duration(seconds: 10));
    return _decode(response);
  }

  Future<Map<String, dynamic>> act({
    required String roomCode,
    required String playerId,
    String playerToken = '',
    required String handId,
    required int actionVersion,
    required String action,
    int amount = 0,
  }) async {
    final response = await _httpClient
        .post(
          Uri.parse('$baseUrl/api/rooms/$roomCode/hand/action'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $playerToken'
          },
          body: jsonEncode({
            'playerId': playerId,
            'handId': handId,
            'actionVersion': actionVersion,
            'action': action,
            'amount': amount,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String? code;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final candidate = decoded['code'];
          if (const {
            'STALE_ACTION',
            'OUT_OF_TURN',
            'HAND_ALREADY_ACTIVE',
            'INVALID_AMOUNT',
            'NOT_HOST',
            'HAND_NOT_ACTIVE',
            'INSUFFICIENT_ELIGIBLE_PLAYERS',
            'NOT_YOUR_TURN',
            'ILLEGAL_ACTION',
            'ROOM_NOT_FOUND',
            'ROOM_FULL',
            'HAND_IN_PROGRESS',
            'INVALID_REQUEST',
            'UNAUTHORIZED',
            'UNAUTHORIZED_PLAYER'
          }.contains(candidate)) {
            code = candidate as String;
          }
        }
      } on FormatException {/* Never expose server response bodies. */}
      throw ApiException(response.statusCode, 'Request rejected.', code);
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}

class ApiException implements Exception {
  ApiException(this.statusCode, this.body, [this.code]);

  final int statusCode;
  final String body;
  final String? code;

  @override
  String toString() => code == 'UNAUTHORIZED_PLAYER'
      ? 'Player session is no longer authorized. Return home and join a new room.'
      : code == null
          ? 'Request failed. Check your connection and retry.'
          : 'Request rejected ($code). Wait for the latest state and retry.';
}
