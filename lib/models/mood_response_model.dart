import 'package:cloud_firestore/cloud_firestore.dart';

class MoodResponseModel {
  final String id;
  // userId ko userName se badalna behtar hai, taaki Admin screen se match ho
  final String userName; 
  final String email;
  final String mood;
  final String prompt; // <-- 1. PROMPT PROPERTY ADD KAREIN
  final DateTime timestamp;

  MoodResponseModel({
    required this.id,
    required this.userName,
    required this.email,
    required this.mood,
    required this.prompt, // <-- 2. CONSTRUCTOR MEIN ADD KAREIN
    required this.timestamp,
  });

  factory MoodResponseModel.fromMap(String id, Map<String, dynamic> map) {
    return MoodResponseModel(
      id: id,
      // Firestore se 'userName' field padhein, agar na mile toh 'userId' padhein
      userName: map['userName'] ?? map['userId'] ?? 'Unknown',
      email: map['email'] ?? 'No email',
      mood: map['mood'] ?? 'No mood',
      prompt: map['prompt'] ?? 'N/A', // <-- 3. FIREBASE SE PROMPT PADHEIN
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // toMap function User app me data save karne ke liye hota hai
  Map<String, dynamic> toMap() {
    return {
      'userName': userName,
      'email': email,
      'mood': mood,
      'prompt': prompt, // Make sure prompt is saved
      'timestamp': FieldValue.serverTimestamp(), // Best practice
    };
  }
}