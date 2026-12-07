import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class MonasebtyApi {
  MonasebtyApi(this.plannerId);

  final String plannerId;
  static const _configuredUrl = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl => _configuredUrl.isNotEmpty
      ? _configuredUrl
      : (kIsWeb ? 'http://localhost:8080/api/v1' : 'http://10.0.2.2:8080/api/v1');

  Map<String, String> get _headers => {
    'content-type': 'application/json',
    'x-planner-id': plannerId,
  };

  Future<Map<String, dynamic>> loadPlanner() async {
    final response = await http
        .get(Uri.parse('$baseUrl/planner'), headers: _headers)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw StateError('Planner API returned ${response.statusCode}.');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> loadVenues() async {
    final response = await http
        .get(Uri.parse('$baseUrl/venues'), headers: _headers)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw StateError('Venue API returned ${response.statusCode}.');
    }
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  Future<void> savePlanner(Map<String, Object?> snapshot) async {
    final response = await http
        .put(Uri.parse('$baseUrl/planner'), headers: _headers, body: jsonEncode(snapshot))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw StateError('Planner API returned ${response.statusCode}.');
    }
  }

  Future<Map<String, dynamic>> createQuote(Map<String, Object> quote) async {
    final response = await http
        .post(Uri.parse('$baseUrl/quote-requests'), headers: _headers, body: jsonEncode(quote))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 201) {
      throw StateError('Quote API returned ${response.statusCode}.');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
