import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

import 'package:server/middleware/auth_middleware.dart';
import 'package:server/routes/auth_routes.dart';
import 'package:server/routes/db_routes.dart';

Future<void> main() async {
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final allowedOrigin = Platform.environment['ALLOWED_ORIGIN'] ?? '';
  final frontendUrl = Platform.environment['FRONTEND_URL'] ?? '';
  final adminEmail = Platform.environment['ADMIN_EMAIL'] ?? '';
  final googleClientId = Platform.environment['GOOGLE_CLIENT_ID'] ?? '';
  final googleClientSecret = Platform.environment['GOOGLE_CLIENT_SECRET'] ?? '';
  final googleAuthRedirectUri =
      Platform.environment['GOOGLE_AUTH_REDIRECT_URI'] ?? '';
  final databaseUrl = Platform.environment['DATABASE_URL'] ?? '';

  final authRoutes = AuthRoutes(
    adminEmail: adminEmail,
    googleClientId: googleClientId,
    googleClientSecret: googleClientSecret,
    redirectUri: googleAuthRedirectUri,
    frontendUrl: frontendUrl,
  );

  final dbRoutes = DbRoutes(databaseUrl: databaseUrl);

  final app = Router();

  app.get('/health', (Request request) {
    return Response.ok(
      '{"status": "healthy"}',
      headers: {'Content-Type': 'application/json'},
    );
  });

  app.mount('/api/auth/', authRoutes.router.call);
  app.mount(
    '/api/db/',
    const Pipeline()
        .addMiddleware(authMiddleware(authRoutes))
        .addHandler(dbRoutes.router.call),
  );

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_corsMiddleware(allowedOrigin))
      .addHandler(app.call);

  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
  print('Server running on http://${server.address.host}:${server.port}');
}

/// CORS middleware that allows requests from the frontend origin.
Middleware _corsMiddleware(String allowedOrigin) {
  return (Handler handler) {
    return (Request request) async {
      if (request.method == 'OPTIONS') {
        return Response.ok('', headers: {
          'Access-Control-Allow-Origin': allowedOrigin,
          'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
          'Access-Control-Allow-Headers': 'Content-Type, Authorization',
          'Access-Control-Max-Age': '86400',
        });
      }

      final response = await handler(request);
      return response.change(headers: {
        'Access-Control-Allow-Origin': allowedOrigin,
      });
    };
  };
}
