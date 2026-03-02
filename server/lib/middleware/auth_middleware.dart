import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../routes/auth_routes.dart';

/// Middleware that verifies admin tokens on protected routes.
///
/// Checks the Bearer token against the AuthRoutes token store.
Middleware authMiddleware(AuthRoutes authRoutes) {
  return (Handler innerHandler) {
    return (Request request) async {
      final authHeader = request.headers['authorization'];

      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return Response(
          401,
          body: jsonEncode({'error': 'Missing or invalid Authorization header'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      final token = authHeader.substring(7);

      if (!authRoutes.isValidToken(token)) {
        return Response(
          401,
          body: jsonEncode({'error': 'Invalid or expired token'}),
          headers: {'Content-Type': 'application/json'},
        );
      }

      return innerHandler(request);
    };
  };
}
