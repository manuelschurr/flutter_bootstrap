import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _loading = false;
  bool _loggedIn = false;
  String? _error;
  bool _dbChecking = false;
  Map<String, dynamic>? _dbResult;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Check if returning from Google OAuth callback with token
    final params = Uri.base.queryParameters;

    final token = params['auth_token'];
    final authError = params['auth_error'];

    if (token != null && token.isNotEmpty) {
      ApiService.setToken(token);
      setState(() => _loggedIn = true);
      return;
    }

    if (authError != null) {
      setState(() => _error = _errorMessage(authError));
      return;
    }

    // Check if we have a stored token from a previous session
    if (ApiService.isAuthenticated) {
      setState(() => _loading = true);
      final valid = await ApiService.verifyToken();
      if (valid && mounted) {
        setState(() {
          _loggedIn = true;
          _loading = false;
        });
        return;
      }
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _signInWithGoogle() {
    setState(() {
      _loading = true;
      _error = null;
    });

    launchUrl(
      Uri.parse('${ApiService.baseUrl}/api/auth/google/connect'),
      webOnlyWindowName: '_self',
    );
  }

  Future<void> _signOut() async {
    await ApiService.logout();
    if (mounted) {
      setState(() => _loggedIn = false);
    }
  }

  Future<void> _checkDb() async {
    setState(() {
      _dbChecking = true;
      _dbResult = null;
    });
    final result = await ApiService.checkDbStatus();
    if (mounted) {
      setState(() {
        _dbChecking = false;
        _dbResult = result;
      });
    }
  }

  String _errorMessage(String code) {
    switch (code) {
      case 'oauth_denied':
        return 'Google login was cancelled';
      case 'unauthorized':
        return 'This Google account is not authorized';
      case 'token_exchange_failed':
        return 'Could not verify Google login';
      case 'userinfo_failed':
        return 'Could not retrieve account info';
      default:
        return 'Login failed ($code)';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_loggedIn) ...[
                const Icon(Icons.check_circle, color: Colors.green, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Successfully logged in with Google',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: _signOut,
                  child: const Text('Sign out'),
                ),
                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 16),
                Text(
                  'Database',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                if (_dbResult != null) ...[
                  Icon(
                    _dbResult!['connected'] == true
                        ? Icons.check_circle
                        : Icons.error,
                    color: _dbResult!['connected'] == true
                        ? Colors.green
                        : Colors.red,
                    size: 40,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _dbResult!['connected'] == true
                        ? 'Connected — ${_dbResult!['serverTime']}'
                        : 'Failed — ${_dbResult!['error']}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _dbResult!['connected'] == true
                          ? Colors.green[700]
                          : Colors.red[700],
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _dbChecking ? null : _checkDb,
                    icon: _dbChecking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.storage, size: 18),
                    label: Text(_dbChecking ? 'Checking...' : 'Check DB'),
                  ),
                ),
              ] else ...[
                const Text(
                  'Sign In',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in with your Google account',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 24),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(color: Colors.red[900]),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _signInWithGoogle,
                    icon: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label:
                        Text(_loading ? 'Redirecting...' : 'Sign in with Google'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
