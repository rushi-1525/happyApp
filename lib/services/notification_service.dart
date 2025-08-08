// lib/services/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  factory NotificationService() => instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // एंड्रॉइड के लिए इनिशियलाइज़ेशन सेटिंग्स
    // '@mipmap/ic_launcher' आपके ऐप के आइकन का उपयोग करेगा
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    
    // प्लगइन को इनिशियलाइज़ करें
    await _notificationsPlugin.initialize(initializationSettings);
  }

  // नोटिफिकेशन दिखाने वाला मुख्य फंक्शन
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'mood_prompt_channel_id', // चैनल का यूनिक आईडी
      'Mood Prompts',           // चैनल का नाम
      channelDescription: 'Notifications for new mood prompts.',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);
        
    await _notificationsPlugin.show(
      id,
      title,
      body,
      platformDetails,
    );
  }
}