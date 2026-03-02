import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

class ApiService {
  static const String _tokenKey = 'auth_token';
  static String? _authToken;

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  /// Check if user is currently authenticated.
  static bool get isAuthenticated => _authToken != null;

  /// Store token in memory and localStorage.
  static void setToken(String? token) {
    _authToken = token;
    if (token != null) {
      web.window.localStorage.setItem(_tokenKey, token);
    } else {
      web.window.localStorage.removeItem(_tokenKey);
    }
  }

  /// Restore token from localStorage (call at app startup).
  static void loadStoredToken() {
    final stored = web.window.localStorage.getItem(_tokenKey);
    if (stored != null && stored.isNotEmpty) {
      _authToken = stored;
    }
  }

  /// Verify token is still valid with backend.
  static Future<bool> verifyToken() async {
    if (_authToken == null) return false;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/auth/verify'),
        headers: _authHeaders,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['valid'] == true;
      }
    } catch (_) {}
    setToken(null);
    return false;
  }

  /// Logout and clear stored token.
  static Future<void> logout() async {
    try {
      await http.post(
        Uri.parse('$baseUrl/api/auth/logout'),
        headers: _authHeaders,
      );
    } finally {
      setToken(null);
    }
  }

  /// Check database connectivity via the backend.
  static Future<Map<String, dynamic>> checkDbStatus() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/db/status'),
        headers: _authHeaders,
      );
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'connected': false, 'error': e.toString()};
    }
  }

  static Map<String, String> get _authHeaders => {
        'Content-Type': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };
}
