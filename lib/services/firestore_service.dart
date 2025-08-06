import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:happay_flutter/models/mood_response_model.dart';
import 'package:happay_flutter/models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Check if email exists in invited users
  Future<bool> isEmailInvited(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.trim())
          .get();
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Error checking email invitation: $e'); // Print error for debugging
      return false;
    }
  }

  // Get all mood responses
  Stream<List<MoodResponseModel>> getMoodResponses() {
    return _firestore
        .collection('moodResponses')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MoodResponseModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  // Submit mood response
  // *** YEH FUNCTION UPDATE KIYA GAYA HAI ***
  Future<void> submitMoodResponse({
    required String userId,
    required String email,
    required String mood,
    required String prompt, // <-- Prompt parameter add kiya
  }) async {
    try {
      // Ab humein model ka object nahi banana padega,
      // seedha Map bana kar bhejenge kyunki timestamp server dega.
      final moodData = {
        'userId': userId,
        'email': email,
        'mood': mood,
        'prompt': prompt,
        'timestamp': FieldValue.serverTimestamp(), // Hamesha server time
      };

      await _firestore.collection('moodResponses').add(moodData);
    } catch (e) {
      // Original error ko re-throw karna behtar hai
      throw Exception('Failed to submit mood: ${e.toString()}');
    }
  }

  // Get all users
  Stream<List<UserModel>> getUsers() {
    return _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserModel.fromMap(doc.data()))
            .toList());
  }

  // Add invited user
  // *** YEH FUNCTION UPDATE KIYA GAYA HAI ***
  Future<void> addInvitedUser(String email) async {
    try {
      await _firestore.collection('users').add({
        'email': email.trim().toLowerCase(),
        'role': 'user',
        'invitedBy': 'admin', // Data consistent rakha
        'createdAt': FieldValue.serverTimestamp(), // Hamesha server time
      });
    } catch (e) {
      throw Exception('Failed to add invited user: ${e.toString()}');
    }
  }
}