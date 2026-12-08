import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _user;
  bool _loading = true;
  String? _error;

  UserModel? get user => _user;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;
  bool get isOwner => _user?.role == UserRole.owner;
  bool get isUser => _user?.role == UserRole.user;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    try {
      if (AppEnv.isFirebaseReady) {
        _authService.authStateChanges.listen((User? firebaseUser) async {
          if (firebaseUser == null) {
            _user = null;
          } else if (_user == null || _user!.uid != firebaseUser.uid) {
            _user = await _authService.getUserProfile(firebaseUser.uid);
          }
          _loading = false;
          notifyListeners();
        });
      } else {
        _user = await _authService.restoreSession();
        _loading = false;
        notifyListeners();
      }
    } catch (e) {
      _loading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _authService.login(email, password);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required UserModel profile,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _authService.registerUser(
        email: email,
        password: password,
        profile: profile,
      );
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _error = null;
    notifyListeners();
  }

  Future<bool> updateProfile(UserModel updated) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _authService.updateProfile(updated);
      _user = updated;
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
