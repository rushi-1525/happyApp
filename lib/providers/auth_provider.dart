// lib/providers/auth_provider.dart (पुश नोटिफिकेशन के लिए अपडेट किया हुआ)

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:cloud_firestore/cloud_firestore.dart'; // <<<--- जोड़ें
import 'package:firebase_messaging/firebase_messaging.dart'; // <<<--- जोड़ें
import 'package:happay_flutter/models/user_model.dart';
import 'package:happay_flutter/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  late final StreamSubscription<firebase.User?> _authStateSubscription;

  UserModel? _userModel;
  bool _isLoading = true;
  String? _error;

  AuthProvider({required AuthService authService}) : _authService = authService {
    _authStateSubscription =
        _authService.authStateChanges.listen(_onAuthStateChanged);
    
    Future.delayed(const Duration(seconds: 10), () {
      if (_isLoading) {
        _isLoading = false;
        _error = 'Authentication check timeout.';
        notifyListeners();
      }
    });
  }

  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _userModel != null;

  @override
  void dispose() {
    _authStateSubscription.cancel();
    super.dispose();
  }

  void _onAuthStateChanged(firebase.User? firebaseUser) async {
    if (firebaseUser == null) {
      _userModel = null;
      _isLoading = false;
      notifyListeners();
    } else {
      await _fetchAndSetUser(firebaseUser.uid);
      // <<<--- लॉग इन होने के बाद टोकन को सेव करें --- >>>
      await _saveTokenToDatabase(firebaseUser.uid);
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // <<<--- यह नया फंक्शन जोड़ें --- >>>
  Future<void> _saveTokenToDatabase(String uid) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        // user डॉक्यूमेंट को अपडेट करें, अगर वह मौजूद नहीं है तो उसे बनाएं नहीं
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'fcmToken': token,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        });
        print('FCM token saved to Firestore for user: $uid');
      }
    } catch (e) {
      print("Failed to save FCM token: $e");
      // यहाँ हम एरर को अनदेखा कर सकते हैं ताकि ऐप क्रैश न हो
    }
  }

  Future<void> _fetchAndSetUser(String uid) async {
    try {
      _userModel = await _authService.getUserProfile(uid);
    } catch (e) {
      print("Failed to fetch user profile: $e");
      await signOut();
      _userModel = null;
    }
  }

  Future<void> signIn(String email, String password) async {
    await _performAuthAction(() async {
      await _authService.signInWithEmailAndPassword(email, password);
    });
  }

  Future<void> signUp(String name, String email, String password) async {
    await _performAuthAction(() async {
      await _authService.signUpWithEmailAndPassword(name, email, password);
    });
  }

  Future<void> signOut() async {
    // <<<--- साइन आउट होने पर टोकन को हटाने का लॉजिक जोड़ें --- >>>
    if (_userModel != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(_userModel!.uid).update({
          'fcmToken': FieldValue.delete(),
        });
        print('FCM token removed on sign out.');
      } catch (e) {
        print('Could not remove FCM token on sign out: $e');
      }
    }
    await _authService.signOut();
  }

  Future<void> _performAuthAction(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
    }
  }
}