// lib/screens/user_screen.dart (सही इम्पोर्ट के साथ अंतिम संस्करण)

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:happay_flutter/services/notification_service.dart';
import 'package:happay_flutter/providers/auth_provider.dart';

// <<<--- बाकी का पूरा कोड बिल्कुल वैसा ही है जैसा पिछले सही संस्करण में था --- >>>
// ... (यहाँ आपका बाकी का पूरा UserScreen और EmojiButtonWrapper कोड आएगा जो पहले सही था) ...

class UserScreen extends StatefulWidget {
  const UserScreen({super.key});

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> with TickerProviderStateMixin {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String? _selectedMood;
  String _promptMessage = '';
  String? _lastShownPromptMessage;

  DateTime? _lastMoodSubmissionTime;
  bool _canSubmitMood = true;
  Timer? _cooldownTimer;
  Duration _timeRemaining = Duration.zero;
  final Duration _cooldownDuration = const Duration(hours: 2);

  late AnimationController _entryAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late AnimationController _gradientController;

  final List<Map<String, String>> emojis = [
    {'emoji': '😀', 'mood': 'Happy'}, {'emoji': '🙂', 'mood': 'Okay'}, {'emoji': '😐', 'mood': 'Neutral'},
    {'emoji': '😢', 'mood': 'Sad'}, {'emoji': '😠', 'mood': 'Angry'},
  ];

  @override
  void initState() {
    super.initState();
    _loadSeenPromptAndListen();
    _checkCooldownStatus();
    _entryAnimationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnimation = CurvedAnimation(parent: _entryAnimationController, curve: Curves.easeIn);
    _scaleAnimation = CurvedAnimation(parent: _entryAnimationController, curve: Curves.easeOutBack);
    _gradientController = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat(reverse: true);
    _entryAnimationController.forward();
  }

  @override
  void dispose() {
    _entryAnimationController.dispose();
    _gradientController.dispose();
    _cooldownTimer?.cancel();
    super.dispose();
  }
  
  void _checkCooldownStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSubmissionMillis = prefs.getInt('lastMoodSubmissionTime');
    if (lastSubmissionMillis != null) {
      _lastMoodSubmissionTime = DateTime.fromMillisecondsSinceEpoch(lastSubmissionMillis);
      final difference = DateTime.now().difference(_lastMoodSubmissionTime!);
      if (difference < _cooldownDuration) {
        setState(() {
          _canSubmitMood = false;
          _timeRemaining = _cooldownDuration - difference;
        });
        _startTimer();
      }
    }
  }

  void _startTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _cooldownTimer?.cancel();
        return;
      }
      if (_timeRemaining.inSeconds > 0) {
        setState(() => _timeRemaining -= const Duration(seconds: 1));
      } else {
        setState(() => _canSubmitMood = true);
        _cooldownTimer?.cancel();
      }
    });
  }
  
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  void _loadSeenPromptAndListen() async {
    final prefs = await SharedPreferences.getInstance();
    _lastShownPromptMessage = prefs.getString('last_shown_prompt');
    _listenToPrompts();
  }

  void _listenToPrompts() {
    final query = _db.collection('notifications').orderBy('timestamp', descending: true).limit(1);
    query.snapshots().listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final latest = snapshot.docs.first.data();
        final newMessage = latest['message'] as String?;
        if (latest['active'] == true && newMessage != null) {
          if (mounted) {
            setState(() { _promptMessage = newMessage; });
            if (newMessage.isNotEmpty && newMessage != _lastShownPromptMessage) {
              NotificationService.instance.showNotification(id: 0, title: '📝 New Mood Prompt!', body: newMessage);
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (mounted) {
                  _showPromptDialog();
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('last_shown_prompt', newMessage);
                  setState(() { _lastShownPromptMessage = newMessage; });
                }
              });
            }
          }
        }
      }
    });
  }

  Future<void> _handleMoodSelect(String mood, {required bool fromModal}) async {
    if (!fromModal && !_canSubmitMood) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('You can submit your next mood in ${_formatDuration(_timeRemaining)}'), backgroundColor: Colors.orange, behavior: SnackBarBehavior.floating));
      return;
    }
    
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.userModel;
    if (user == null) return;
    final promptToSend = fromModal ? _promptMessage : '';
    try {
      await _db.collection('moodResponses').add({'uid': user.uid, 'email': user.email, 'userName': user.name, 'mood': mood, 'prompt': promptToSend, 'timestamp': FieldValue.serverTimestamp()});
      setState(() { _selectedMood = mood; });

      if (!fromModal) {
        final prefs = await SharedPreferences.getInstance();
        _lastMoodSubmissionTime = DateTime.now();
        await prefs.setInt('lastMoodSubmissionTime', _lastMoodSubmissionTime!.millisecondsSinceEpoch);
        setState(() {
          _canSubmitMood = false;
          _timeRemaining = _cooldownDuration;
        });
        _startTimer();
      }

      if (fromModal) { Navigator.of(context).pop(); }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Thanks for sharing your mood!'), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating));
    }
  }

  Future<void> _handleLogout() async {
    await context.read<AuthProvider>().signOut();
  }
  
  void _showPromptDialog() {
    showGeneralDialog(context: context, barrierDismissible: false, barrierLabel: '', barrierColor: Colors.black.withOpacity(0.5), transitionDuration: const Duration(milliseconds: 400), pageBuilder: (context, anim1, anim2) { return Center(child: ClipRRect(borderRadius: BorderRadius.circular(20), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15), child: Container(width: MediaQuery.of(context).size.width * 0.85, padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.2))), child: Material(color: Colors.transparent, child: Column(mainAxisSize: MainAxisSize.min, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('📝 Mood Prompt', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)), IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(), icon: Transform.rotate(angle: math.pi / 4, child: const Icon(Icons.add, color: Colors.white, size: 28)), onPressed: () => Navigator.of(context).pop())]), const SizedBox(height: 16), Text(_promptMessage, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9))), const SizedBox(height: 24), Wrap(alignment: WrapAlignment.center, spacing: 12.0, runSpacing: 12.0, children: emojis.map((item) {
      return EmojiButtonWrapper(emoji: item['emoji']!, mood: item['mood']!, isSelected: false, onTap: () => _handleMoodSelect(item['mood']!, fromModal: true));
    }).toList())]))))));}, transitionBuilder: (context, anim1, anim2, child) {return FadeTransition(opacity: anim1, child: ScaleTransition(scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack), child: child));});
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final userName = authProvider.userModel?.name?.split(' ').first ?? 'User';

    return Scaffold(
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _gradientController,
            builder: (context, child) => Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.blue.shade200, Colors.purple.shade300, Colors.red.shade200], begin: Alignment.topLeft, end: Alignment.bottomRight, stops: [0.0, _gradientController.value, 1.0]))),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Hi $userName,', style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.w300)),
                        const SizedBox(height: 8),
                        const Text('How are you feeling today?', style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 40),
                        
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: _canSubmitMood ? 1.0 : 0.6,
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.3))),
                            child: Wrap(
                              alignment: WrapAlignment.center, spacing: 12.0, runSpacing: 12.0,
                              children: emojis.map((item) {
                                return EmojiButtonWrapper(
                                  emoji: item['emoji']!,
                                  mood: item['mood']!,
                                  isSelected: _selectedMood == item['mood']!,
                                  onTap: () => _handleMoodSelect(item['mood']!, fromModal: false),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        
                        if (!_canSubmitMood)
                          // Padding(
                          //   padding: const EdgeInsets.only(top: 20.0),
                          //   child: Text(
                          //     // 'Next submission in: ${_formatDuration(_timeRemaining)}',
                          //     style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 2, color: Colors.black38)]),
                          //   ),
                          // ),
                        
                        const SizedBox(height: 40),
                        ElevatedButton.icon(
                          onPressed: _handleLogout,
                          icon: const Icon(Icons.logout, color: Colors.white),
                          label: const Text('Logout', style: TextStyle(color: Colors.white, fontSize: 16)),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.2), elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30), side: BorderSide(color: Colors.white.withOpacity(0.5)))),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmojiButtonWrapper extends StatefulWidget {
  final String emoji;
  final String mood;
  final bool isSelected;
  final VoidCallback onTap;
  
  const EmojiButtonWrapper({super.key, required this.emoji, required this.mood, required this.isSelected, required this.onTap});

  @override
  State<EmojiButtonWrapper> createState() => _EmojiButtonWrapperState();
}

class _EmojiButtonWrapperState extends State<EmojiButtonWrapper> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.25).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTap() {
    widget.onTap();
    _animationController.forward().then((_) => _animationController.reverse());
  }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: ScaleTransition(scale: _scaleAnimation, child: AnimatedContainer(duration: const Duration(milliseconds: 200), padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: widget.isSelected ? Colors.white.withOpacity(0.9) : Colors.white.withOpacity(0.4), borderRadius: BorderRadius.circular(15), border: widget.isSelected ? Border.all(color: Colors.deepPurple.shade300, width: 2.5) : null, boxShadow: widget.isSelected ? [BoxShadow(color: Colors.deepPurple.withOpacity(0.3), blurRadius: 10, spreadRadius: 2)] : []), child: Column(children: [Text(widget.emoji, style: const TextStyle(fontSize: 40)), const SizedBox(height: 4), Text(widget.mood, style: TextStyle(fontSize: 12, color: widget.isSelected ? Colors.deepPurple : Colors.white, fontWeight: widget.isSelected ? FontWeight.bold : FontWeight.normal))]))));
  }
}