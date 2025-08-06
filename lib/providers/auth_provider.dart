// lib/providers/auth_provider.dart

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:happay_flutter/models/user_model.dart';
import 'package:happay_flutter/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  late final StreamSubscription<firebase.User?> _authStateSubscription;

  UserModel? _userModel;
  // isLoading की शुरुआती वैल्यू true रखें ताकि ऐप खुलने पर initial check के लिए लोडर दिखे।
  bool _isLoading = true;
  String? _error;

  AuthProvider({required AuthService authService}) : _authService = authService {
    // कंस्ट्रक्टर में auth state को सुनें। यह ऐप के शुरू होते ही चलेगा।
    _authStateSubscription =
        _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  // Getters
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _userModel != null;

  @override
  void dispose() {
    _authStateSubscription.cancel();
    super.dispose();
  }

  // === यह फंक्शन आपके स्टेट मैनेजमेंट का दिल है ===
  // जब भी यूजर लॉग इन या लॉग आउट होगा, यह अपने आप चलेगा।
  void _onAuthStateChanged(firebase.User? firebaseUser) async {
    if (firebaseUser == null) {
      // यूजर लॉग आउट हो गया है
      _userModel = null;
      _isLoading = false; // जांच पूरी हुई
      notifyListeners();
    } else {
      // यूजर लॉग इन है, उसका प्रोफाइल Firestore से लाओ
      await _fetchAndSetUser(firebaseUser.uid);
      _isLoading = false; // प्रोफाइल लाने के बाद ही लोडिंग खत्म करें
      notifyListeners();
    }
  }
  
  // Firestore से यूजर का डेटा और रोल लाने वाला फंक्शन
  Future<void> _fetchAndSetUser(String uid) async {
    try {
      // AuthService का उपयोग करें
      _userModel = await _authService.getUserProfile(uid);
    } catch (e) {
      print("Failed to fetch user profile: $e");
      // अगर प्रोफाइल नहीं मिलता है, तो सुरक्षा के लिए साइन आउट कर दें
      await signOut();
      _userModel = null;
    }
  }

  // === Auth एक्शन अब और भी सरल हो गए हैं ===

  Future<void> signIn(String email, String password) async {
    // यह फंक्शन अब केवल ऑथेंटिकेशन को ट्रिगर करेगा।
    await _performAuthAction(() async {
      await _authService.signInWithEmailAndPassword(email, password);
      // सफल होने पर, _onAuthStateChanged अपने आप बाकी का काम कर देगा।
    });
  }

  Future<void> signUp(String name, String email, String password) async {
    await _performAuthAction(() async {
      await _authService.signUpWithEmailAndPassword(name, email, password);
    });
  }

  // साइन आउट फंक्शन
  Future<void> signOut() async {
    await _authService.signOut();
    // _userModel को null पर सेट करने और notifyListeners() को कॉल करने का काम
    // अब _onAuthStateChanged खुद कर लेगा, जिससे कोड और भी साफ हो जाता है।
  }

  // यह हेल्पर फंक्शन अब रेस कंडीशन को हैंडल करने के लिए सही है।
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