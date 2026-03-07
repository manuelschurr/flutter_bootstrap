import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoading = false;

  bool get isAuthenticated => AuthService.instance.isLoggedIn;
  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    await AuthService.instance.initialize();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> handleAuthToken(String token) async {
    _isLoading = true;
    notifyListeners();
    await AuthService.instance.handleAuthToken(token);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await AuthService.instance.signOut();
    notifyListeners();
  }
}
