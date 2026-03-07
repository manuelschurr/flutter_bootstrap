import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/auth_service.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  bool _dbChecking = false;
  Map<String, dynamic>? _dbResult;

  Future<void> _checkDb() async {
    setState(() {
      _dbChecking = true;
      _dbResult = null;
    });
    final result = await AuthService.instance.checkDbStatus();
    if (mounted) {
      setState(() {
        _dbChecking = false;
        _dbResult = result;
      });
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
              const Icon(Icons.check_circle, color: Colors.green, size: 64),
              const SizedBox(height: 16),
              Text(
                'Successfully logged in with Google',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => context.read<AuthProvider>().signOut(),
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
            ],
          ),
        ),
      ),
    );
  }
}
