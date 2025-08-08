// lib/services/auth_service.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:happay_flutter/models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signInWithEmailAndPassword(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw Exception('Login Failed: ${e.message}');
    } catch (e) {
      throw Exception('An unknown error occurred during login.');
    }
  }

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

        await _firestore.collection('users').doc(userCredential.user!.uid).set(userModel.toMap());
      }
    } on FirebaseAuthException catch (e) {
      throw Exception('Signup Failed: ${e.message}');
    } catch (e) {
      throw Exception('An unknown error occurred during signup.');
    }
  }
  
  Future<bool> isEmailInvited(String email) async {

    return true;
  }


  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Failed to sign out.');
    }
  }
  Future<UserModel> getUserProfile(String uid) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        // <<<--- अब यह कॉल सही है क्योंकि fromMap को सिर्फ एक आर्गुमेंट चाहिए
        return UserModel.fromMap(userDoc.data()!);
      } else {
        throw Exception('User profile not found in the database.');
      }
    } catch (e) {
      print("Error getting user profile: $e");
      rethrow; 
    }
  }
}