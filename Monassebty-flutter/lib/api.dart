import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'calendar.dart';

class ApiError implements Exception {
  const ApiError(this.code);
  final int code;
  bool get temporary => code == 0 || code >= 500 || code == 429 || code == 408;
}

class MonasebtyApi {
  const MonasebtyApi([this._token]);
  final String? _token;
  static const _configuredUrl = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl {
    if (_configuredUrl.isNotEmpty) {
      return _configuredUrl.replaceFirst(RegExp(r'/+$'), '');
    }
    if (kIsWeb) {
      // The built app shares its origin with the API, including the LAN preview.
      // Flutter's development server runs on a separate port.
      final page = Uri.base;
      return (kDebugMode ? page.replace(port: 8080) : page)
          .resolve('/api/v1')
          .toString();
    }
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080/api/v1'
        : 'http://localhost:8080/api/v1';
  }

  Future<dynamic> _request(
    String path, [
    String method = 'GET',
    Map<String, Object?>? data,
  ]) async {
    final request = http.Request(method, Uri.parse('$baseUrl/$path'));
    if (_token != null) request.headers['authorization'] = 'Bearer $_token';
    if (data != null) {
      request.headers['content-type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(data);
    }
    try {
      final response = await request
          .send()
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiError(response.statusCode);
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on TimeoutException {
      throw const ApiError(0);
    } on http.ClientException {
      throw const ApiError(0);
    }
  }

  Future<Map<String, dynamic>> catalog() async {
    final data = await _request('catalog') as Map<String, dynamic>;
    syncClock(data['serverTime']);
    return data;
  }

  Future<void> refreshClock() async {
    final data = await _request('clock') as Map<String, dynamic>;
    syncClock(data['serverTime']);
  }

  Future<Map<String, dynamic>> plannerTemplate() async =>
      await _request('planner-template');

  Future<Map<String, dynamic>> loadSnapshot() async {
    final data = await Future.wait([catalog(), _request('planner')]);
    return {
      ...data.first as Map<String, dynamic>,
      ...data.last as Map<String, dynamic>,
    };
  }

  Future<void> savePlanner(Map<String, Object?> snapshot) async {
    await _request('planner', 'PUT', snapshot);
  }

  Future<Map<String, dynamic>> createQuote(Map<String, Object> quote) async =>
      await _request('quote-requests', 'POST', quote);

  Future<Map<String, dynamic>> authenticate(
    Map<String, String> fields,
    bool register,
  ) async =>
      await _request(register ? 'auth/register' : 'auth/login', 'POST', fields);
  Future<void> logout() async {
    await _request('auth/logout', 'POST');
  }

  Future<void> editProfile(Map<String, String> profile) async {
    await _request('profile', 'PUT', profile);
  }

  Future<Map<String, dynamic>> planner() async => await _request('planner');
  Future<Map<String, dynamic>> profile() async => await _request('profile');
  Future<Map<String, dynamic>> vendor() async => await _request('vendor');
  Future<Map<String, dynamic>> createVendorListing(
    Map<String, Object?> payload,
  ) async => await _request('vendor/listings', 'POST', payload);
  Future<Map<String, dynamic>> updateVendorListing(
    String id,
    Map<String, Object?> payload,
  ) async => await _request('vendor/listings/$id', 'PUT', payload);
  Future<void> deleteVendorListing(String id) async {
    await _request('vendor/listings/$id', 'DELETE');
  }

  Future<void> setAvailable(String venue, DateTime date, bool available) async {
    await _request('vendor/availability', 'PUT', {
      'venue': venue,
      'date': dayKey(date),
      'available': available,
    });
  }

  Future<Map<String, dynamic>> adminDashboard() async =>
      await _request('admin/dashboard');
  Future<Map<String, dynamic>> adminUsers() async =>
      await _request('admin/users');
  Future<void> updateAdminUser(String id, {String? role}) async {
    await _request('admin/users/$id', 'PUT', {'role': ?role});
  }

  Future<void> deleteAdminUser(String id) async {
    await _request('admin/users/$id', 'DELETE');
  }

  Future<Map<String, dynamic>> createAdminListing(
    Map<String, Object?> payload,
  ) async => await _request('admin/listings', 'POST', payload);
  Future<Map<String, dynamic>> updateAdminListing(
    String id,
    Map<String, Object?> payload,
  ) async => await _request('admin/listings/$id', 'PUT', payload);
  Future<void> deleteAdminListing(String id) async {
    await _request('admin/listings/$id', 'DELETE');
  }

  Future<Map<String, dynamic>> vendorsForReview() async =>
      await _request('admin/vendors');
  Future<void> reviewVendor(String id, {String? venue, bool? approve}) async {
    final allow = approve ?? (venue != null);
    await _request('admin/vendors', 'PUT', {
      'id': id,
      'decision': allow ? 'approve' : 'reject',
      if (allow && venue != null) 'venue': venue,
    });
  }

  Future<List<Map<String, dynamic>>> orders() async {
    final result = await _request('orders');
    return (result['orders'] as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> purchase(
    String id,
    String venue,
    DateTime date,
    int price,
  ) async => await _request('orders', 'POST', {
    'requestId': id,
    'venue': venue,
    'date': dayKey(date),
    'expectedPrice': price,
  });
}
