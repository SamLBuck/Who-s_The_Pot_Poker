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
    required String handId,
    required int actionVersion,
    required String action,
    int amount = 0,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/rooms/$roomCode/hand/action'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'playerId': playerId,
        'handId': handId,
        'actionVersion': actionVersion,
        'action': action,
        'amount': amount,
      }),
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final decoded = jsonDecode(response.body);
      throw ApiException(response.statusCode, response.body,
          decoded is Map<String, dynamic> ? decoded['code']?.toString() : null);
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
  String toString() => 'ApiException($statusCode): $body';
}
