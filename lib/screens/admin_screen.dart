// lib/screens/admin_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

// <<< --- PROVIDER और AuthProvider को इम्पोर्ट करें --- >>>
import 'package:happay_flutter/providers/auth_provider.dart';
import 'package:happay_flutter/models/mood_response_model.dart';
import 'package:happay_flutter/models/notification_model.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation =
        CurvedAnimation(parent: _animationController, curve: Curves.easeOut);
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String _getEmoji(String? mood) {
    switch (mood) {
      case 'Happy': return '😀';
      case 'Okay': return '🙂';
      case 'Neutral': return '😐';
      case 'Sad': return '😢';
      case 'Angry': return '😠';
      default: return '📝';
    }
  }

  void _showInviteUserDialog() {
    final inviteEmailController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        // यह कोड सही है, कोई बदलाव नहीं
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Invite User'),
          content: TextField(
            controller: inviteEmailController,
            decoration: const InputDecoration(
              labelText: 'User Email',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (inviteEmailController.text.isNotEmpty) {
                  await FirebaseFirestore.instance.collection('users').add({
                    'email': inviteEmailController.text.trim().toLowerCase(),
                    'role': 'user',
                    'invitedBy': 'admin',
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('User invited successfully!')),
                  );
                }
              },
              child: const Text('Invite'),
            ),
          ],
        );
      },
    );
  }

  void _showSendPromptDialog() {
    final promptTextController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        // यह कोड सही है, कोई बदलाव नहीं
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Send Custom Prompt'),
          content: TextField(
            controller: promptTextController,
            decoration: const InputDecoration(
              labelText: 'Type your prompt here',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (promptTextController.text.isNotEmpty) {
                  await FirebaseFirestore.instance.collection('notifications').add({
                    'message': promptTextController.text.trim(),
                    'timestamp': FieldValue.serverTimestamp(),
                    'active': true,
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Mood prompt sent!')),
                  );
                }
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
  }

  // === LOGOUT FUNCTION KO USER SCREEN KI TARAH UPDATE KIYA GAYA HAI ===
  Future<void> _handleLogout() async {
    // बस AuthProvider से signOut को कॉल करें।
    // AuthWrapper का लॉजिक अपने आप यूजर को /login पर भेज देगा।
    // आपको Navigator को मैन्युअल रूप से मैनेज करने की कोई जरूरत नहीं है।
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      '📊 Mood Dashboard',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00B894),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _showSendPromptDialog,
                      child: const Text(
                        'Send Mood Prompt',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.white),
                      ),
                    ),
                    _buildLatestPromptWidget(),
                    const SizedBox(height: 10),
                    Expanded(child: _buildResponsesList()),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 30,
            left: 30,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.logout, color: Colors.white),
              label: const Text('Logout', style: TextStyle(color: Colors.white)),
              onPressed: _handleLogout, // <<< --- यह अब सही और सरल फंक्शन को कॉल कर रहा है
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showInviteUserDialog,
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
        tooltip: 'Invite User',
      ),
    );
  }

  Widget _buildLatestPromptWidget() {
    // यह विजेट सही है, इसमें कोई बदलाव नहीं
    final stream = FirebaseFirestore.instance
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots();
    return StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const SizedBox.shrink();
          }
          final prompt = NotificationModel.fromSnapshot(snapshot.data!.docs.first);
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFDFF9FB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Last Prompt: ${prompt.message}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF0984E3),
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        });
  }

  Widget _buildResponsesList() {
    // यह विजेट भी सही है, इसमें कोई बदलाव नहीं
    final stream = FirebaseFirestore.instance
        .collection('moodResponses')
        .orderBy('timestamp', descending: true)
        .snapshots();
    return StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No mood responses yet.'));
          }
          final responses = snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return MoodResponseModel.fromMap(doc.id, data);
          }).toList();
          return ListView.builder(
              itemCount: responses.length,
              itemBuilder: (context, index) {
                final response = responses[index];
                final time = DateFormat.jm().format(response.timestamp);
                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: Text(_getEmoji(response.mood), style: const TextStyle(fontSize: 42)),
                    title: Text(
                      response.email,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${response.mood} at $time'),
                        if (response.prompt.isNotEmpty && response.prompt != 'N/A')
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              'Prompt: "${response.prompt}"',
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              });
        });
  }
}