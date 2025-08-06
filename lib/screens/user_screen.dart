// lib/screens/user_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:happay_flutter/providers/auth_provider.dart';


class UserScreen extends StatefulWidget {
  const UserScreen({super.key});

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String? _selectedMood;
  String _promptMessage = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final List<Map<String, String>> emojis = [
    {'emoji': '😀', 'mood': 'Happy'},
    {'emoji': '🙂', 'mood': 'Okay'},
    {'emoji': '😐', 'mood': 'Neutral'},
    {'emoji': '😢', 'mood': 'Sad'},
    {'emoji': '😠', 'mood': 'Angry'},
  ];

  @override
  void initState() {
    super.initState();
    _listenToPrompts();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeIn);
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _listenToPrompts() {
    final query = _db.collection('notifications').orderBy('timestamp', descending: true).limit(1);
    query.snapshots().listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final latest = snapshot.docs.first.data();
        if (latest['active'] == true && latest['message'] != null) {
          if (mounted) {
            setState(() {
              _promptMessage = latest['message'];
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _promptMessage.isNotEmpty) {
                _showPromptDialog();
              }
            });
          }
        }
      }
    });
  }

  Future<void> _handleMoodSelect(String mood) async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.userModel;
    if (user == null) return;
    try {
      await _db.collection('moodResponses').add({
        'uid': user.uid,
        'email': user.email,
        'userName': user.name,
        'mood': mood,
        'prompt': _promptMessage,
        'timestamp': FieldValue.serverTimestamp(),
      });
      setState(() {
        _selectedMood = mood;
      });
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Thanks! You selected "$mood"')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  Future<void> _handleLogout() async {
    await context.read<AuthProvider>().signOut();
  }
  
  // === DIALOG KO UPDATE KIYA GAYA HAI ===
  void _showPromptDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      // <<< --- यहाँ context का नाम बदलकर dialogContext कर दिया गया है --- >>>
      builder: (BuildContext dialogContext) { 
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.all(0),
          contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          title: null, 
          content: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('📝 Mood Prompt', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Text(_promptMessage, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.black87)),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: emojis.map((item) {
                      return _buildEmojiButton(item['emoji']!, item['mood']!, fromModal: true);
                    }).toList(),
                  ),
                ],
              ),
              Positioned(
                top: -36,
                right: -32,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () {
                    // <<< --- अब यहाँ dialogContext का उपयोग करें --- >>>
                    Navigator.of(dialogContext).pop();
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final userName = authProvider.userModel?.name ?? 'User';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFD),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Hi $userName, how are you today?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
                ),
                const SizedBox(height: 30),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: emojis.map((item) {
                    return _buildEmojiButton(item['emoji']!, item['mood']!);
                  }).toList(),
                ),
                if (_selectedMood != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 30.0),
                    child: Text('You selected: $_selectedMood', style: const TextStyle(fontSize: 16, color: Colors.green)),
                  ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: _handleLogout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6666),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 3,
                  ),
                  child: const Text('Logout', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmojiButton(String emoji, String mood, {bool fromModal = false}) {
    final isSelected = _selectedMood == mood && !fromModal;
    final screenWidth = MediaQuery.of(context).size.width;
    final buttonSize = (screenWidth / 5) - 16;

    return GestureDetector(
      onTap: () => _handleMoodSelect(mood),
      child: Container(
        width: buttonSize,
        height: buttonSize + 15,
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFA3D8F4) : const Color(0xFFE8ECF4),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 2))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 34)),
            const SizedBox(height: 5),
            Text(mood, style: const TextStyle(fontSize: 12, color: Color(0xFF333333))),
          ],
        ),
      ),
    );
  }
}