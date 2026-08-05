import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String? _token;

  void setAuthToken(String? token) => _token = token;

  String? get authToken => _token;

  Uri _uri(String path) {
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/$'), '');
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$normalized');
  }

  Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    if (ApiConfig.apiKey.isNotEmpty) {
      headers['x-api-key'] = ApiConfig.apiKey;
    }
    return headers;
  }

  Future<T> request<T>(
    String path, {
    String method = 'GET',
    Object? body,
    T Function(dynamic json)? parse,
  }) async {
    final uri = _uri(path);
    late http.Response res;
    try {
      final encoded = body == null ? null : jsonEncode(body);
      switch (method.toUpperCase()) {
        case 'GET':
          res = await http.get(uri, headers: _headers());
          break;
        case 'POST':
          res = await http.post(uri, headers: _headers(), body: encoded);
          break;
        case 'PATCH':
          res = await http.patch(uri, headers: _headers(), body: encoded);
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: _headers(), body: encoded);
          break;
        default:
          throw ApiException('Unsupported method $method');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        'Cannot reach the API. Check your network and API_BASE.',
      );
    }

    if (res.statusCode == 401) {
      throw ApiException('Session expired. Please sign in again.', statusCode: 401);
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_errorMessage(res), statusCode: res.statusCode);
    }

    if (res.body.isEmpty) {
      return (parse != null ? parse(null) : null) as T;
    }

    final decoded = jsonDecode(res.body);
    if (parse != null) return parse(decoded);
    return decoded as T;
  }

  String _errorMessage(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map && body['message'] != null) {
        final msg = body['message'];
        if (msg is List) return msg.join(', ');
        if (msg is String) return msg;
      }
    } catch (_) {}
    return res.body.isNotEmpty ? res.body : 'API error ${res.statusCode}';
  }

  Future<Map<String, dynamic>> login(String username, String password) {
    return request<Map<String, dynamic>>(
      '/api/auth/login',
      method: 'POST',
      body: {'username': username, 'password': password},
      parse: (json) => Map<String, dynamic>.from(json as Map),
    );
  }

  Future<Map<String, dynamic>> getBootstrap() {
    return request<Map<String, dynamic>>(
      '/api/bootstrap',
      parse: (json) => Map<String, dynamic>.from(json as Map),
    );
  }

  Future<Map<String, dynamic>> saveAttendance(Map<String, dynamic> body) {
    return request<Map<String, dynamic>>(
      '/api/attendance',
      method: 'POST',
      body: body,
      parse: (json) => Map<String, dynamic>.from(json as Map),
    );
  }

  Future<void> patchAttendance(String dateKey, String studentId, Map<String, dynamic> patch) {
    return request<void>(
      '/api/sessions/$dateKey/attendance/$studentId',
      method: 'PATCH',
      body: patch,
      parse: (_) {},
    );
  }

  Future<void> deleteAttendance(String dateKey, String studentId) {
    return request<void>(
      '/api/sessions/$dateKey/attendance/$studentId',
      method: 'DELETE',
      parse: (_) {},
    );
  }

  Future<void> updateSessionTopic(String dateKey, String topic) {
    return request<void>(
      '/api/sessions/$dateKey/topic',
      method: 'PATCH',
      body: {'topic': topic},
      parse: (_) {},
    );
  }

  Future<void> saveActivity(String dateKey, Map<String, dynamic> body) {
    return request<void>(
      '/api/sessions/$dateKey/activities',
      method: 'POST',
      body: body,
      parse: (_) {},
    );
  }

  Future<void> deleteActivity(String dateKey, String activityId) {
    return request<void>(
      '/api/sessions/$dateKey/activities/$activityId',
      method: 'DELETE',
      parse: (_) {},
    );
  }
}
