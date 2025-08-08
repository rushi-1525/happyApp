// lib/models/user_model.dart (अंतिम और सही कोड)

import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  // fromMap को अब सिर्फ एक आर्गुमेंट (map) की जरूरत है
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      // हम uid को सीधे मैप से प्राप्त कर रहे हैं
      uid: map['uid'] ?? '',
      name: map['name'] ?? 'No Name',
      email: map['email'] ?? 'No Email',
      role: map['role'] ?? 'user',
      // Timestamp को DateTime में बदलने का सही और सुरक्षित तरीका
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  // toMap मेथड में uid को भी शामिल करना सुनिश्चित करें
  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // <<<--- नया उपयोगकर्ता बनाते समय यह बहुत महत्वपूर्ण है
      'name': name,
      'email': email,
      'role': role,
      'createdAt': createdAt, // Firestore इसे अपने आप Timestamp में बदल देगा
    };
  }
}