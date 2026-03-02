import 'package:flutter/material.dart';

import 'screens/login_page.dart';
import 'services/api_service.dart';

void main() {
  ApiService.loadStoredToken();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Flutter Bootstrap',
      home: LoginPage(),
    );
  }
}
