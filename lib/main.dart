import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'screens/auth_page.dart';
import 'screens/main_page.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.instance.initialize();

  // Check URL for OAuth callback token
  final params = Uri.base.queryParameters;
  final authToken = params['auth_token'];

  final authProvider = AuthProvider();
  if (authToken != null && authToken.isNotEmpty) {
    await authProvider.handleAuthToken(authToken);
  }

  runApp(MainApp(authProvider: authProvider));
}

class MainApp extends StatelessWidget {
  final AuthProvider authProvider;

  const MainApp({super.key, required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: authProvider,
      child: MaterialApp(
        title: 'Flutter Bootstrap',
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
        home: const HomeScreen(),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (auth.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (auth.isAuthenticated) {
          return const MainPage();
        }
        return const AuthPage();
      },
    );
  }
}
