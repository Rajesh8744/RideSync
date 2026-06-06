import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  bool _isLoading = false;
  String _errorMessage = '';

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  String get errorMessage => _errorMessage;
  String get displayName => _user?.displayName ?? 'Rider';
  String get uid => _user?.uid ?? '';
  String? get photoUrl => _user?.photoURL;
  String? get email => _user?.email;

  AuthProvider() {
    _authService.authStateChanges.listen((User? newUser) {
      _user = newUser;
      notifyListeners();
    });
    // Check current user on boot
    _user = _authService.currentUser;
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _errorMessage = '';
    try {
      final user = await _authService.signInWithGoogle();
      _setLoading(false);
      return user != null;
    } catch (e) {
      _errorMessage = e.toString();
      _setLoading(false);
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.signOut();
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
