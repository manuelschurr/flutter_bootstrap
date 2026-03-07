import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class AuthService {
  static final AuthService instance = AuthService._();
  AuthService._();

  static const String _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const String _tokenKey = 'auth_token';

  String? _accessToken;

  String get apiBaseUrl => _apiBaseUrl;
  bool get isLoggedIn => _accessToken != null;
  String? get accessToken => _accessToken;

  /// Initialize by restoring saved token and verifying it.
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString(_tokenKey);

    if (_accessToken != null) {
      final valid = await verifyToken();
      if (!valid) {
        _accessToken = null;
        await prefs.remove(_tokenKey);
      }
    }
  }

  /// Start Google OAuth by launching the connect URL.
  void startGoogleSignIn() {
    launchUrl(
      Uri.parse('$_apiBaseUrl/api/auth/google/connect'),
      webOnlyWindowName: '_self',
    );
  }

  /// Handle a token received from OAuth callback.
  Future<bool> handleAuthToken(String token) async {
    _accessToken = token;
    final valid = await verifyToken();
    if (valid) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      return true;
    }
    _accessToken = null;
    return false;
  }

  /// Verify the current token with the backend.
  Future<bool> verifyToken() async {
    if (_accessToken == null) return false;
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/api/auth/verify'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['valid'] == true) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  /// Check database connectivity via the backend.
  Future<Map<String, dynamic>> checkDbStatus() async {
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/api/db/status'),
        headers: {
          'Content-Type': 'application/json',
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
      );
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'connected': false, 'error': e.toString()};
    }
  }

  /// Sign out — clear token on server and locally.
  Future<void> signOut() async {
    try {
      if (_accessToken != null) {
        await http.post(
          Uri.parse('$_apiBaseUrl/api/auth/logout'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_accessToken',
          },
        );
      }
    } finally {
      _accessToken = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    }
  }
}
