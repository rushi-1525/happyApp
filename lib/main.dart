// lib/main.dart (लोकल नोटिफिकेशन के लिए सही किया हुआ)

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

// <<<--- firebase_messaging को हटा दिया गया है --- >>>
// <<<--- सिर्फ notification_service को इम्पोर्ट करें --- >>>
import 'package:happay_flutter/services/notification_service.dart';

// Services और Providers
import 'package:happay_flutter/services/auth_service.dart';
import 'package:happay_flutter/providers/auth_provider.dart';

// Screens
import 'package:happay_flutter/screens/login_screen.dart';
import 'package:happay_flutter/screens/signup_screen.dart';
import 'package:happay_flutter/screens/admin_screen.dart';
import 'package:happay_flutter/screens/user_screen.dart';
import 'package:happay_flutter/screens/auth_wrapper.dart';

import 'package:happay_flutter/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // <<<--- main फंक्शन को यहाँ सरल बना दिया गया है --- >>>
    
    // 1. फायरबेस को इनिशियलाइज़ करें
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('Firebase initialized successfully');

    // 2. हमारी लोकल नोटिफिकेशन सर्विस को इनिशियलाइज़ करें
    await NotificationService.instance.init();
    print('Notification service initialized successfully');

  } catch (e) {
    print('Initialization error: $e');
  }
  
  runApp(const MyApp());
}

// <<<--- _setupFcm() फंक्शन को हटा दिया गया है क्योंकि उसकी अब जरूरत नहीं है --- >>>


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // आपका MyApp विजेट बिल्कुल सही है, इसमें कोई बदलाव नहीं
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
        theme: ThemeData(
          primarySwatch: Colors.deepPurple,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          fontFamily: 'Roboto',
          scaffoldBackgroundColor: Colors.grey[50],
          appBarTheme: const AppBarTheme(
            elevation: 0,
            backgroundColor: Colors.deepPurple,
            titleTextStyle: TextStyle(fontFamily: 'Roboto', fontSize: 20, fontWeight: FontWeight.bold),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          )
        ),
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => LoginScreen(),
          '/signup': (context) => const SignupScreen(),
          '/admin': (context) => const AdminScreen(),
          '/user': (context) => const UserScreen(),
        },
      ),
    );
  }
}