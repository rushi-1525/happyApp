// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:happay_flutter/providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // <<< isLoading स्टेट अब AuthProvider से आएगा
  // bool _isLoading = false; को हटा दें

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // === LOGIN LOGIC KO PURI TARAH SE BADAL DIYA GAYA HAI ===
  // यह अब बहुत सरल और सही है।
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // AuthProvider को एक्सेस करें
    final authProvider = context.read<AuthProvider>();

    try {
      // बस AuthProvider के signIn मेथड को कॉल करें। बाकी सब वह खुद करेगा।
      await authProvider.signIn(
        _emailController.text.trim().toLowerCase(),
        _passwordController.text.trim(),
      );

      // सफल होने पर, AuthWrapper अपने आप नेविगेट कर देगा।
      // हमें यहाँ Navigator.push... कॉल करने की कोई जरूरत नहीं है।

    } catch (e) {
      // अगर AuthProvider कोई एरर फेंकता है, तो उसे दिखाएं
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.error ?? 'An unknown error occurred.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // AuthProvider को सुनें ताकि isLoading स्टेट मिल सके
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ... आपका UI कोड बहुत अच्छा है, उसे वैसे ही रखें ...
                  Icon(Icons.lock_outline, size: 60, color: Colors.blueAccent),
                  SizedBox(height: 16),
                  Text('Welcome Back!', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                  SizedBox(height: 8),
                  Text('Sign in to continue', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                  SizedBox(height: 40),

                  TextFormField(
                    controller: _emailController,
                    decoration: InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty || !value.contains('@')) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 16),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.vpn_key_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password cannot be empty';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 24),

                  // लोडर और बटन को AuthProvider के isLoading से कंट्रोल करें
                  authProvider.isLoading
                      ? Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('Sign In', style: TextStyle(fontSize: 18, color: Colors.white)),
                        ),
                  SizedBox(height: 20),

                  GestureDetector(
                    onTap: () {
                      if (!authProvider.isLoading) {
                        Navigator.pushNamed(context, '/signup');
                      }
                    },
                    child: Text.rich(
                      TextSpan(
                        text: "New here? ",
                        style: TextStyle(color: Colors.grey[700]),
                        children: [
                          TextSpan(
                            text: 'Create Account',
                            style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// <<< --- यहाँ से उन सभी प्लेसहोल्डर स्क्रीन्स को डिलीट कर दिया गया है --- >>>