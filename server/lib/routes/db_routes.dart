import 'dart:convert';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Minimal database routes to verify Neon connectivity.
class DbRoutes {
  final String _databaseUrl;

  DbRoutes({required String databaseUrl}) : _databaseUrl = databaseUrl;

  Router get router {
    final router = Router();
    router.get('/status', _status);
    return router;
  }

  // ─── GET /status ──────────────────────────────────────────────
  // Opens a connection to Neon, runs SELECT NOW(), and returns
  // the server timestamp — proving the full pipeline works.

  Future<Response> _status(Request request) async {
    if (_databaseUrl.isEmpty) {
      return Response.ok(
        jsonEncode({'connected': false, 'error': 'DATABASE_URL not configured'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    Connection? conn;
    try {
      final endpoint = Endpoint(
        host: Uri.parse(_databaseUrl).host,
        port: Uri.parse(_databaseUrl).port == 0
            ? 5432
            : Uri.parse(_databaseUrl).port,
        database: Uri.parse(_databaseUrl).pathSegments.isNotEmpty
            ? Uri.parse(_databaseUrl).pathSegments.first
            : '',
        username: Uri.parse(_databaseUrl).userInfo.split(':').first,
        password: Uri.parse(_databaseUrl).userInfo.contains(':')
            ? Uri.parse(_databaseUrl).userInfo.split(':').sublist(1).join(':')
            : null,
      );

      conn = await Connection.open(
        endpoint,
        settings: ConnectionSettings(sslMode: SslMode.require),
      );

      final result = await conn.execute('SELECT NOW()');
      final serverTime = result.first.first.toString();

      return Response.ok(
        jsonEncode({'connected': true, 'serverTime': serverTime}),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      print('[DB] Connection error: $e');
      return Response.ok(
        jsonEncode({'connected': false, 'error': e.toString()}),
        headers: {'Content-Type': 'application/json'},
      );
    } finally {
      await conn?.close();
    }
  }
}
