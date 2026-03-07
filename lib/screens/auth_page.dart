import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkForAuthError();
  }

  void _checkForAuthError() {
    final params = Uri.base.queryParameters;
    final authError = params['auth_error'];
    if (authError != null) {
      setState(() => _error = _errorMessage(authError));
    }
  }

  void _signInWithGoogle() {
    setState(() {
      _loading = true;
      _error = null;
    });
    AuthService.instance.startGoogleSignIn();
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
          ),
        ),
      ),
    );
  }
}
