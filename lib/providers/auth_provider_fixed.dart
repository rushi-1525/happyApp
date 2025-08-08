// lib/providers/auth_provider.dart - Fixed version

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:happay_flutter/models/user_model.dart';
import 'package:happay_flutter/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  late final StreamSubscription<firebase.User?> _authStateSubscription;

  UserModel? _userModel;
  bool _isLoading = true;
  String? _error;
  bool _isInitialized = false;

  AuthProvider({required AuthService authService}) : _authService = authService {
    _initializeAuth();
  }

  // Getters
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _userModel != null;
  bool get isInitialized => _isInitialized;

  Future<void> _initializeAuth() async {
    try {
      // Listen to auth state changes
      _authStateSubscription = _authService.authStateChanges.listen(
        _onAuthStateChanged,
        onError: (error) {
          _handleError('Auth Error: ${error.toString()}');
        },
      );

      // Add a timeout to prevent infinite loading
      Timer(const Duration(seconds: 6), () {
        if (!_isInitialized && _isLoading) {
          _handleError('Authentication timeout. Please check your connection and restart the app.');
        }
      });
    } catch (e) {
      _handleError('Failed to initialize auth: ${e.toString()}');
    }
  }

  void _handleError(String errorMessage) {
    _isLoading = false;
    _error = errorMessage;
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _onAuthStateChanged(firebase.User? firebaseUser) async {
    try {
      if (firebaseUser == null) {
        // User is logged out
        _userModel = null;
        _error = null;
      } else {
        // User is logged in, fetch profile
        await _fetchAndSetUser(firebaseUser.uid);
      }
      
      _isLoading = false;
      _isInitialized = true;
      _error = null;
      notifyListeners();
    } catch (e) {
      _handleError('Failed to process auth state: ${e.toString()}');
    }
  }

  Future<void> _fetchAndSetUser(String uid) async {
    try {
      _userModel = await _authService.getUserProfile(uid);
      
      // If user profile doesn't exist, create a basic one
      if (_userModel == null && firebase.FirebaseAuth.instance.currentUser != null) {
        final currentUser = firebase.FirebaseAuth.instance.currentUser!;
        _userModel = UserModel(
          uid: uid,
          name: currentUser.displayName ?? 'User',
          email: currentUser.email ?? '',
          role: 'user',
          createdAt: DateTime.now(),
        );
      }
    } catch (e) {
      // Create a basic user model if profile fetch fails
      _userModel = UserModel(
        uid: uid,
        name: 'User',
        email: '',
        role: 'user',
        createdAt: DateTime.now(),
      );
    }
  }

  @override
  void dispose() {
    _authStateSubscription.cancel();
    super.dispose();
  }

  // Retry initialization
  Future<void> retryInitialization() async {
    _isLoading = true;
    _error = null;
    _isInitialized = false;
    notifyListeners();
    
    await _initializeAuth();
  }

  // Auth actions
  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.signInWithEmailAndPassword(email, password);
    } catch (e) {
      _isLoading = false;
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signUp(String name, String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.signUpWithEmailAndPassword(name, email, password);
    } catch (e) {
      _isLoading = false;
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _authService.signOut();
      _userModel = null;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }
}
