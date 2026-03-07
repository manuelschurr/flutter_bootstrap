import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Single-user admin authentication via Google OAuth (server-side flow).
///
/// The flow:
/// 1. Frontend redirects to GET /google/connect
/// 2. Server redirects to Google OAuth consent screen
/// 3. Google redirects back to GET /google/callback
/// 4. Server verifies the user's email, creates a session token,
///    and redirects to the frontend with the token in the URL.
class AuthRoutes {
  final String _adminEmail;
  final String _googleClientId;
  final String _googleClientSecret;
  final String _redirectUri;
  final String _frontendUrl;
  final Map<String, DateTime> _validTokens = {};

  AuthRoutes({
    required String adminEmail,
    required String googleClientId,
    required String googleClientSecret,
    required String redirectUri,
    required String frontendUrl,
  })  : _adminEmail = adminEmail.toLowerCase(),
        _googleClientId = googleClientId,
        _googleClientSecret = googleClientSecret,
        _redirectUri = redirectUri,
        _frontendUrl = frontendUrl;

  Router get router {
    final router = Router();
    router.get('/google/connect', _startGoogleLogin);
    router.get('/google/callback', _handleGoogleCallback);
    router.post('/logout', _logout);
    router.get('/verify', _verify);
    return router;
  }

  /// Validate a session token — used by auth middleware.
  bool isValidToken(String token) {
    final expiry = _validTokens[token];
    if (expiry == null) return false;
    if (DateTime.now().isAfter(expiry)) {
      _validTokens.remove(token);
      return false;
    }
    return true;
  }

  // ─── GET /google/connect ─────────────────────────────────────
  // Redirects the user to Google's OAuth consent screen.

  Future<Response> _startGoogleLogin(Request request) async {
    if (_googleClientId.isEmpty || _redirectUri.isEmpty) {
      return Response.internalServerError(
        body: jsonEncode({'error': 'OAuth not configured'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final state = _generateNonce();

    final authUrl = Uri.https(
      'accounts.google.com',
      '/o/oauth2/v2/auth',
      {
        'client_id': _googleClientId,
        'redirect_uri': _redirectUri,
        'response_type': 'code',
        'scope': 'openid email profile',
        'access_type': 'online',
        'state': state,
        'prompt': 'select_account',
      },
    );

    return Response.found(authUrl.toString());
  }

  // ─── GET /google/callback ────────────────────────────────────
  // Handles Google's OAuth callback:
  // 1. Exchanges the auth code for tokens
  // 2. Gets the user's email from the access token
  // 3. Validates the email
  // 4. Creates a session token and redirects to the frontend

  Future<Response> _handleGoogleCallback(Request request) async {
    final error = request.url.queryParameters['error'];
    if (error != null) {
      return Response.found('$_frontendUrl?auth_error=oauth_denied');
    }

    final code = request.url.queryParameters['code'];
    if (code == null) {
      return Response.found('$_frontendUrl?auth_error=no_code');
    }

    try {
      // Step 1: Exchange authorization code for access token
      final tokenResponse = await http.post(
        Uri.parse('https://oauth2.googleapis.com/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'code': code,
          'client_id': _googleClientId,
          'client_secret': _googleClientSecret,
          'redirect_uri': _redirectUri,
          'grant_type': 'authorization_code',
        },
      );

      if (tokenResponse.statusCode != 200) {
        print('[AUTH] Token exchange failed: ${tokenResponse.body}');
        return Response.found('$_frontendUrl?auth_error=token_exchange_failed');
      }

      final tokens = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
      final accessToken = tokens['access_token'] as String?;

      if (accessToken == null) {
        return Response.found('$_frontendUrl?auth_error=no_access_token');
      }

      // Step 2: Get user info from Google
      final userInfoResponse = await http.get(
        Uri.parse('https://www.googleapis.com/oauth2/v2/userinfo'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (userInfoResponse.statusCode != 200) {
        print('[AUTH] Failed to get user info: ${userInfoResponse.body}');
        return Response.found('$_frontendUrl?auth_error=userinfo_failed');
      }

      final userInfo =
          jsonDecode(userInfoResponse.body) as Map<String, dynamic>;
      final email = (userInfo['email'] as String?)?.toLowerCase();

      // Step 3: Validate the email
      if (email == null || email != _adminEmail) {
        print('[AUTH] Unauthorized email: $email (expected $_adminEmail)');
        return Response.found('$_frontendUrl?auth_error=unauthorized');
      }

      // Step 4: Create a session token
      final sessionToken = _generateSessionToken();
      _validTokens[sessionToken] = DateTime.now().add(
        const Duration(hours: 24),
      );

      // Clean up expired tokens
      _validTokens.removeWhere((_, exp) => DateTime.now().isAfter(exp));

      print('[AUTH] Login successful for $email');

      return Response.found('$_frontendUrl?auth_token=$sessionToken');
    } catch (e) {
      print('[AUTH] Error during Google callback: $e');
      return Response.found('$_frontendUrl?auth_error=server_error');
    }
  }

  // ─── POST /logout ────────────────────────────────────────────

  Future<Response> _logout(Request request) async {
    final authHeader = request.headers['authorization'];
    if (authHeader != null && authHeader.startsWith('Bearer ')) {
      _validTokens.remove(authHeader.substring(7));
    }
    return Response.ok(
      jsonEncode({'message': 'Logged out'}),
      headers: {'Content-Type': 'application/json'},
    );
  }

  // ─── GET /verify ─────────────────────────────────────────────

  Future<Response> _verify(Request request) async {
    final authHeader = request.headers['authorization'];
    if (authHeader == null || !authHeader.startsWith('Bearer ')) {
      return Response(
        401,
        body: jsonEncode({'valid': false}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final token = authHeader.substring(7);
    if (isValidToken(token)) {
      return Response.ok(
        jsonEncode({'valid': true}),
        headers: {'Content-Type': 'application/json'},
      );
    }
    return Response(
      401,
      body: jsonEncode({'valid': false}),
      headers: {'Content-Type': 'application/json'},
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────

  String _generateSessionToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return sha256.convert(bytes).toString();
  }

  String _generateNonce() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }
}
