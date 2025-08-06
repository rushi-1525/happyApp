// lib/main.dart

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

// Services और Providers
import 'package:happay_flutter/services/auth_service.dart';
import 'package:happay_flutter/providers/auth_provider.dart';

// Screens - सभी स्क्रीन को उनकी अपनी फाइलों से इम्पोर्ट करें
import 'package:happay_flutter/screens/login_screen.dart';
import 'package:happay_flutter/screens/signup_screen.dart';
import 'package:happay_flutter/screens/admin_screen.dart';
import 'package:happay_flutter/screens/user_screen.dart';
import 'package:happay_flutter/screens/auth_wrapper.dart';

import 'package:happay_flutter/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // 1. पहले AuthService को रजिस्टर करें
        Provider<AuthService>(create: (_) => AuthService()),
        
        // 2. फिर AuthProvider को बनाएं और उसे AuthService दें
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            // context.read का उपयोग करके ऊपर बनाई गई AuthService को प्राप्त करें
            authService: context.read<AuthService>(),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Happay Flutter',
        theme: ThemeData( // आपका थीम कोड बहुत अच्छा है!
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          )
        ),

        // AuthWrapper को ऐप के होम के रूप में सेट करें
        home: const AuthWrapper(),

        // Named routes - यहाँ से 'const' हटा दिया गया है
        routes: {
          '/login': (context) => LoginScreen(),
          '/signup': (context) => SignupScreen(),
          '/admin': (context) => AdminScreen(),
          '/user': (context) => UserScreen(),
        },
      ),
    );
  }
}