import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final dynamic data;

  ApiException(this.message, {this.statusCode = 0, this.data});

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();

  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://snehamaf.harixtechsolutions.com',
  );

  static const String _sessionKey = '360auto_mobile_session_v1';

  static String? _authToken;
  static String? _refreshToken;
  static Future<bool>? _refreshFuture;

  static Future<void> saveSession({
    required String? token,
    required String? refreshToken,
  }) async {
    _authToken = (token != null && token.isNotEmpty) ? token : null;
    _refreshToken =
        (refreshToken != null && refreshToken.isNotEmpty) ? refreshToken : null;
    final prefs = await SharedPreferences.getInstance();
    if (_authToken != null && _refreshToken != null) {
      await prefs.setString(
        _sessionKey,
        jsonEncode({'token': _authToken, 'refreshToken': _refreshToken}),
      );
    } else {
      await prefs.remove(_sessionKey);
    }
  }

  static Future<void> clearSession() async {
    _authToken = null;
    _refreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  static Future<Map<String, dynamic>> _performRequest(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    String? token,
    bool includeAuth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final effectiveToken = includeAuth ? (token ?? _authToken) : null;
    if (effectiveToken != null && effectiveToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $effectiveToken';
    }

    http.Response res;
    try {
      final encoded = body != null ? jsonEncode(body) : null;
      switch (method.toUpperCase()) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 25));
          break;
        case 'PATCH':
          res = await http
              .patch(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 25));
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 25));
          break;
        case 'DELETE':
          res = await http
              .delete(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 25));
          break;
        default:
          res = await http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 25));
      }
    } catch (e) {
      throw ApiException(
        'Network request failed: Unable to reach the server.',
        statusCode: 0,
      );
    }

    Map<String, dynamic> data = {};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        } else {
          data = {'data': decoded};
        }
      } catch (_) {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          throw ApiException(
            'The server returned invalid JSON (${res.statusCode}).',
            statusCode: res.statusCode,
          );
        }
        data = {'error': res.body};
      }
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = data['error']?.toString() ?? 'Request failed (${res.statusCode})';
      throw ApiException(msg, statusCode: res.statusCode, data: data);
    }

    return data;
  }

  static Future<bool> _renewSession() async {
    final currentRefresh = _refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) return false;
    if (_refreshFuture != null) return _refreshFuture!;

    _refreshFuture = () async {
      try {
        final session = await _performRequest(
          '/api/auth/refresh',
          method: 'POST',
          body: {'refreshToken': currentRefresh},
          includeAuth: false,
        );
        await saveSession(
          token: session['token']?.toString(),
          refreshToken: session['refreshToken']?.toString(),
        );
        return _authToken != null;
      } catch (_) {
        await clearSession();
        return false;
      } finally {
        _refreshFuture = null;
      }
    }();

    return _refreshFuture!;
  }

  static Future<Map<String, dynamic>?> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionKey);
      if (raw == null || raw.isEmpty) return null;
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      _refreshToken = saved['refreshToken']?.toString();
      if (_refreshToken == null || !(await _renewSession())) return null;
      return await _performRequest('/api/state');
    } catch (_) {
      await clearSession();
      return null;
    }
  }

  static Future<Map<String, dynamic>> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    try {
      return await _performRequest(path, method: method, body: body);
    } on ApiException catch (error) {
      if (error.statusCode != 401 ||
          _refreshToken == null ||
          path == '/api/auth/refresh') {
        rethrow;
      }
      final renewed = await _renewSession();
      if (!renewed) rethrow;
      return await _performRequest(path, method: method, body: body);
    }
  }
}
