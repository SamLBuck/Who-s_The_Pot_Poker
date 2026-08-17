import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({http.Client? httpClient, this.baseUrl = 'http://localhost:8081'})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;
  final String baseUrl;

  Future<Map<String, dynamic>> createRoom() async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/rooms'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'hostName': 'Table administrator'}),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> joinRoom(
      String roomCode, String playerName) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/rooms/join'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'roomCode': roomCode, 'playerName': playerName}),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> startHand(
      String roomCode, String administratorId) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/rooms/$roomCode/hand/start'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'administratorId': administratorId}),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> act({
    required String roomCode,
    required String playerId,
    required String action,
    int amount = 0,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/rooms/$roomCode/hand/action'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'playerId': playerId,
        'action': action,
        'amount': amount,
      }),
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(response.statusCode, response.body);
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}

class ApiException implements Exception {
  ApiException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => 'ApiException($statusCode): $body';
}
