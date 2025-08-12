// lib/services/notification_service.dart (आपके कोड में ज़रूरी सुधारों के साथ)

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:happay_flutter/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  factory NotificationService() => instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
    
    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: onDidReceiveNotificationResponse,
    );
  }
  
  Future<void> showNotificationWithActions({
    required String title,
    required String body,
    required String promptId,
    required List<String> actions,
  }) async {
    final List<AndroidNotificationAction> androidActions = actions.map((action) {
      String emoji;
      switch (action.toLowerCase()) {
        case 'happy': emoji = '😀'; break;
        case 'okay': emoji = '🙂'; break;
        case 'neutral': emoji = '😐'; break;
        case 'sad': emoji = '😢'; break;
        case 'angry': emoji = '😠'; break;
        default: emoji = action;
      }
      return AndroidNotificationAction(action, emoji, showsUserInterface: false);
    }).toList();

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'mood_prompt_channel_id',
      'Mood Prompts',
      channelDescription: 'Notifications for new mood prompts.',
      importance: Importance.max,
      priority: Priority.high,
      actions: androidActions,
      styleInformation: BigTextStyleInformation(body),
      // <<< सुधार #1: नोटिफिकेशन को टैप करने पर वह अपने आप बंद हो जाएगा
      autoCancel: true, 
    );

    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
    
    final String payload = jsonEncode({
      'promptId': promptId,
      'promptText': body,
    });
            
    await _notificationsPlugin.show(
      promptId.hashCode,
      title,
      body,
      platformDetails,
      payload: payload,
    );
  }

  // <<< सुधार #2: नोटिफिकेशन को हटाने के लिए एक नया फंक्शन
  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }
}


@pragma('vm:entry-point')
void onDidReceiveNotificationResponse(NotificationResponse response) async {
  final String? mood = response.actionId;
  final String? payload = response.payload;

  if (mood != null && mood.isNotEmpty && payload != null && payload.isNotEmpty) {
    final Map<String, dynamic> payloadData = jsonDecode(payload);

    // पेलोड से प्रॉम्प्ट का टेक्स्ट और आईडी निकालें
    final String promptText = payloadData['promptText'] ?? '';
    final String promptId = payloadData['promptId'] ?? '';

    // <<< सुधार #2: क्लिक होने पर नोटिफिकेशन को हटाएं
    if (promptId.isNotEmpty) {
      await NotificationService.instance.cancelNotification(promptId.hashCode);
    }
    
    // अब डेटाबेस में सेव करें
    await saveMoodFromBackground(mood: mood, prompt: promptText);
  }
}

@pragma('vm:entry-point')
Future<void> saveMoodFromBackground({required String mood, required String prompt}) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('user_id');

  // <<< सुधार #3: अब हम यह भी जांच रहे हैं कि userId खाली तो नहीं है
  if (userId != null && userId.isNotEmpty) {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        await FirebaseFirestore.instance.collection('moodResponses').add({
          'uid': userId, // अब यहाँ हमेशा एक सही uid आएगी
          'email': userData['email'] ?? 'N/A',
          'userName': userData['name'] ?? 'N/A',
          'mood': mood,
          'prompt': prompt, // अब यहाँ सही प्रॉम्प्ट टेक्स्ट आएगा
          'timestamp': FieldValue.serverTimestamp(),
          'source': 'Notification',
        });
        print("Mood response saved successfully with correct UID: $userId");
      } else {
        print("Could not save mood: User document does not exist for uid: $userId");
      }
    } catch (e) {
      print("Error saving mood from background: $e");
    }
  } else {
    print("Could not save mood from background: User ID was null or empty.");
  }
}