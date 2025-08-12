// lib/main.dart (एरर फिक्स के साथ अंतिम संस्करण)

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:happay_flutter/services/notification_service.dart';
import 'package:happay_flutter/services/auth_service.dart';
import 'package:happay_flutter/providers/auth_provider.dart';
import 'package:happay_flutter/screens/auth_wrapper.dart';
import 'package:happay_flutter/firebase_options.dart';
import 'package:happay_flutter/screens/login_screen.dart';
import 'package:happay_flutter/screens/signup_screen.dart';
import 'package:happay_flutter/screens/admin_screen.dart';
import 'package:happay_flutter/screens/user_screen.dart';

// यह टॉप-लेवल फंक्शन फोरग्राउंड और बैकग्राउंड दोनों तरह के डेटा मैसेज को हैंडल करेगा
@pragma('vm:entry-point')
Future<void> handleFirebaseMessage(RemoteMessage message) async {
  // सुनिश्चित करें कि Firebase शुरू है
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // नोटिफिकेशन सर्विस को शुरू करें
  await NotificationService.instance.init();
  
  print("Data message received: ${message.messageId}");

  // 'data' पेलोड से जानकारी निकालें (हमेशा message.data का उपयोग करें)
  final title = message.data['title'] as String?;
  final body = message.data['body'] as String?;
  final promptId = message.data['promptId'] as String?;
  final actionsPayload = message.data['actions'] as String?;

  // अगर सभी जानकारी मौजूद है, तो एक्शन बटन वाला नोटिफिकेशन दिखाएं
  if (title != null && body != null && promptId != null && actionsPayload != null) {
    print('Showing notification with actions...');
    final actions = actionsPayload.split(',');
    await NotificationService.instance.showNotificationWithActions(
      title: title,
      body: body,
      promptId: promptId,
      actions: actions,
    );
  } else {
    print('Data payload was incomplete, cannot show notification.');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Supabase को इनिशियलाइज़ करें
    await Supabase.initialize(
      url: 'https://wwuhccfnykbaszoxskug.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind3dWhjY2ZueWtiYXN6b3hza3VnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ4OTExNTMsImV4cCI6MjA3MDQ2NzE1M30.QIMZsCfJRqdq2AVooNDzlbp5WtxBOhnFYiwOOu9vd6o',
    );
    print('Supabase initialized successfully');

    // फायरबेस को इनिशियलाइज़ करें
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('Firebase initialized successfully');

    // <<< --- बदला हुआ: अब दोनों हैंडलर एक ही फंक्शन को कॉल करते हैं --- >>>
    // बैकग्राउंड संदेशों के लिए हैंडलर सेट करें
    FirebaseMessaging.onBackgroundMessage(handleFirebaseMessage);
    
    // फोरग्राउंड संदेशों को सुनने के लिए सेटअप करें
    _setupForegroundNotifications();

  } catch (e) {
    print('Initialization error: $e');
  }
  
  runApp(const MyApp());
}

void _setupForegroundNotifications() {
  // जब ऐप खुला हो, तो आने वाले संदेशों को सुनें
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    print('Got a message whilst in the foreground!');
    // <<< --- बदला हुआ: अब यह सही फंक्शन को कॉल कर रहा है --- >>>
    handleFirebaseMessage(message);
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            authService: context.read<AuthService>(),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Happay Flutter',
        theme: ThemeData( /* ... आपका थीम ... */ ),
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignupScreen(),
          '/admin': (context) => const AdminScreen(),
          '/user': (context) => const UserScreen(),
        },
      ),
    );
  }
}