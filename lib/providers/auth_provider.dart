// lib/providers/auth_provider.dart (लॉजिकल एरर के लिए सही किया हुआ)

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:happay_flutter/models/user_model.dart';
import 'package:happay_flutter/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  late final StreamSubscription<firebase.User?> _authStateSubscription;

  UserModel? _userModel;
  bool _isLoading = true;
  String? _error;

  AuthProvider({required AuthService authService}) : _authService = authService {
    _authStateSubscription = _authService.authStateChanges.listen(_onAuthStateChanged);
    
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
    } else {
      await _fetchAndSetUser(firebaseUser.uid);
      if (_userModel != null) {
        await _saveTokenToDatabase(firebaseUser.uid);
      }
      _isLoading = false;
    }
    notifyListeners();
  }
  
  Future<void> _saveTokenToDatabase(String uid) async {
    try {
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission();
      final token = await fcm.getToken();
      
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'fcmToken': token,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        print('FCM token saved to Firestore for user: $uid');
      }
    } catch (e) {
      print("Failed to save FCM token: $e");
    }
  }

  Future<void> _fetchAndSetUser(String uid) async {
    try {
      _userModel = await _authService.getUserProfile(uid);
    } catch (e) {
      print("Failed to fetch user profile: $e");
      await _authService.signOut();
      _userModel = null;
    }
  }

  Future<void> signIn(String email, String password) async {
    await _performAuthAction(() => _authService.signInWithEmailAndPassword(email, password));
  }

  Future<void> signUp(String name, String email, String password) async {
    await _performAuthAction(() => _authService.signUpWithEmailAndPassword(name, email, password));
  }

  Future<void> signOut() async {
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

  // <<< --- इस फंक्शन को यहाँ पूरी तरह से ठीक कर दिया गया है --- >>>
  Future<void> _performAuthAction(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      // सफल होने पर, _isLoading को false पर सेट करने का काम _onAuthStateChanged करेगा
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      // <<<--- एरर आने पर लोडर को बंद करें --- >>>
      _isLoading = false; 
      notifyListeners();
    }
    // finally ब्लॉक की अब कोई ज़रूरत नहीं है
  }
}