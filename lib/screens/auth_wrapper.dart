// lib/screens/auth_wrapper.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:happay_flutter/providers/auth_provider.dart';
import 'package:happay_flutter/screens/admin_screen.dart';
import 'package:happay_flutter/screens/login_screen.dart';
import 'package:happay_flutter/screens/user_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // AuthProvider को सुनें। जब भी इसमें बदलाव होगा (notifyListeners), यह विजेट फिर से बनेगा।
    final authProvider = context.watch<AuthProvider>();

    // Debug print to understand the state
    print('AuthWrapper: isLoading=${authProvider.isLoading}, isLoggedIn=${authProvider.isLoggedIn}, error=${authProvider.error}');

    // केस 1: जब हम अभी भी जांच कर रहे हैं कि उपयोगकर्ता लॉग इन है या नहीं
    if (authProvider.isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Loading...', style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
      );
    }

    // केस 2: अगर कोई एरर है
    if (authProvider.error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: ${authProvider.error}'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  // Retry logic
                  final provider = context.read<AuthProvider>();
                  provider.signOut(); // This will trigger a re-check
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    // केस 3: उपयोगकर्ता लॉग इन है
    if (authProvider.isLoggedIn) {
      // अब जांचें कि उपयोगकर्ता का रोल क्या है
      if (authProvider.userModel?.role == 'admin') {
        // अगर रोल 'admin' है, तो AdminScreen दिखाएं
        return const AdminScreen();
      } else {
        // किसी भी अन्य मामले में (जैसे रोल 'user' है या अभी तक लोड नहीं हुआ है), UserScreen दिखाएं
        return const UserScreen();
      }
    }

    // केस 4: उपयोगकर्ता लॉग इन नहीं है
    // LoginScreen दिखाएं
    return LoginScreen();
  }
}