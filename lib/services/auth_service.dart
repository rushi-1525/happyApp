// lib/services/auth_service.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:happay_flutter/models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. उपयोगकर्ता की वर्तमान स्थिति प्राप्त करें
  User? get currentUser => _auth.currentUser;

  // 2. प्रमाणीकरण स्थिति में बदलावों के लिए स्ट्रीम (यह बिल्कुल सही है)
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // 3. ईमेल और पासवर्ड से साइन इन करें (<<< अपडेट किया गया)
  // यह अब कुछ भी रिटर्न नहीं करता है। इसका काम सिर्फ साइन इन को ट्रिगर करना है।
  Future<void> signInWithEmailAndPassword(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      // सफल होने पर, AuthProvider में मौजूद authStateChanges लिस्नर अपने आप चल जाएगा।
    } on FirebaseAuthException catch (e) {
      throw Exception('Login Failed: ${e.message}');
    } catch (e) {
      throw Exception('An unknown error occurred during login.');
    }
  }

  // 4. ईमेल और पासवर्ड से साइन अप करें (<<< अपडेट किया गया)
  // यह भी अब कुछ भी रिटर्न नहीं करता है।
  Future<void> signUpWithEmailAndPassword(String name, String email, String password) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      if (userCredential.user != null) {
        final userModel = UserModel(
          uid: userCredential.user!.uid,
          name: name,
          email: email,
          role: 'user',
          createdAt: DateTime.now(),
        );

        // Firestore में प्रोफाइल बनाएं
        await _firestore.collection('users').doc(userCredential.user!.uid).set(userModel.toMap());
        // सफल होने पर, AuthProvider में मौजूद authStateChanges लिस्नर अपने आप चल जाएगा।
      }
    } on FirebaseAuthException catch (e) {
      throw Exception('Signup Failed: ${e.message}');
    } catch (e) {
      throw Exception('An unknown error occurred during signup.');
    }
  }
  
  // 5. नया मेथड: जांचें कि क्या कोई ईमेल आमंत्रित है (यह अच्छा है, इसे वैसे ही रखें)
  Future<bool> isEmailInvited(String email) async {
    // ... आपकी लॉजिक यहाँ ...
    return true; // डेवलपमेंट के लिए अस्थायी
  }

  // 6. साइन आउट करें (यह बिल्कुल सही है)
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Failed to sign out.');
    }
  }

  // 7. getUserProfile (<<< यह getUserRole की जगह नया और बेहतर मेथड है)
  // AuthProvider इसका उपयोग करके यूजर का पूरा प्रोफाइल (रोल सहित) प्राप्त करेगा।
  Future<UserModel> getUserProfile(String uid) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        // सुनिश्चित करें कि आपके UserModel में fromMap मेथड है
        return UserModel.fromMap(userDoc.data()!);
      } else {
        throw Exception('User profile not found in the database.');
      }
    } catch (e) {
      print("Error getting user profile: $e");
      rethrow; // एरर को AuthProvider तक भेजें ताकि वह इसे हैंडल कर सके
    }
  }
}