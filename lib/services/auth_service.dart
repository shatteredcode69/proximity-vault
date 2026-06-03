import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'logger_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _user;
  bool _isInitialized = false;

  AuthService() {
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      _isInitialized = true;
      notifyListeners();
    });
  }

  User? get currentUser => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitialized => _isInitialized;
  
  // Added to fix the auth_wrapper.dart error
  bool get isLoggedIn => _user != null; 
  
  // Added to fix the notes_list_screen.dart error
  String? get userId => _user?.uid;

  Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Authentication failed';
    } catch (e) {
      return 'An unexpected error occurred';
    }
  }

  // Added to fix the register_screen.dart error
 Future<String?> register(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Registration failed';
    } catch (e) {
      return 'An unexpected error occurred';
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      LoggerService.error('Logout error', e);
    }
  }
}