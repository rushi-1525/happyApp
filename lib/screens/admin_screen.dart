// lib/screens/admin_screen.dart (Supabase इंटीग्रेशन के साथ अंतिम संस्करण)

import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';
import 'package:csv/csv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:file_saver/file_saver.dart';
import 'package:open_filex/open_filex.dart';
// <<< --- Supabase पैकेज को इम्पोर्ट करें --- >>>
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:happay_flutter/providers/auth_provider.dart';
import 'package:happay_flutter/models/mood_response_model.dart';
import 'package:happay_flutter/models/notification_model.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with TickerProviderStateMixin {
  late AnimationController _entryAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late AnimationController _gradientController;

  @override
  void initState() {
    super.initState();
    _entryAnimationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnimation = CurvedAnimation(parent: _entryAnimationController, curve: Curves.easeIn);
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(CurvedAnimation(parent: _entryAnimationController, curve: Curves.easeOut));
    _gradientController = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat(reverse: true);
    _entryAnimationController.forward();
  }

  @override
  void dispose() {
    _entryAnimationController.dispose();
    _gradientController.dispose();
    super.dispose();
  }
  
  // आपका CSV एक्सपोर्ट का लॉजिक वैसा ही है
  Future<void> _exportToCsv() async {
    if (!kIsWeb) {
      var status = await Permission.storage.status;
      if (!status.isGranted) status = await Permission.storage.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Storage permission is required.'), behavior: SnackBarBehavior.floating));
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Exporting data...'), behavior: SnackBarBehavior.floating));
    final querySnapshot = await FirebaseFirestore.instance.collection('moodResponses').orderBy('timestamp', descending: true).get();
    final responses = querySnapshot.docs.map((doc) => MoodResponseModel.fromMap(doc.id, doc.data())).toList();
    if (responses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data to export.'), behavior: SnackBarBehavior.floating));
      return;
    }
    List<List<dynamic>> rows = [];
    rows.add(['Date', 'Time', 'Email', 'Name', 'Mood', 'Prompt']);
    for (var res in responses) {
      rows.add([DateFormat('yyyy-MM-dd').format(res.timestamp), DateFormat.jm().format(res.timestamp), res.email, res.userName ?? 'N/A', res.mood, res.prompt.isNotEmpty ? res.prompt : 'N/A']);
    }
    String csv = const ListToCsvConverter().convert(rows);
    try {
      String fileName = 'mood_responses_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
      final bytes = Uint8List.fromList(csv.codeUnits);
      String? path = await FileSaver.instance.saveFile(name: fileName, bytes: bytes, ext: 'csv', mimeType: MimeType.csv);
      if (path != null || kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('File saved to Downloads'), duration: const Duration(seconds: 5), action: (!kIsWeb && path != null) ? SnackBarAction(label: 'OPEN', onPressed: () => OpenFilex.open(path)) : null));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('File saving cancelled.'), behavior: SnackBarBehavior.floating));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving file: $e'), behavior: SnackBarBehavior.floating));
    }
  }

  String _getEmoji(String? mood) {
    switch (mood) { case 'Happy': return '😀'; case 'Okay': return '🙂'; case 'Neutral': return '😐'; case 'Sad': return '😢'; case 'Angry': return '😠'; default: return '📝'; }
  }

  void _showCustomDialog({required String title, required Widget content, required VoidCallback onConfirm}) {
    showDialog(context: context, barrierColor: Colors.black.withOpacity(0.5), builder: (context) => BackdropFilter(filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), child: AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), backgroundColor: Colors.white.withOpacity(0.9), title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), content: content, actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel', style: TextStyle(color: Colors.grey))), ElevatedButton(onPressed: onConfirm, style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: const Text('Confirm', style: TextStyle(color: Colors.white)))])));
  }

  void _showInviteUserDialog() {
    final inviteEmailController = TextEditingController();
    _showCustomDialog(title: 'Invite User', content: TextField(controller: inviteEmailController, decoration: const InputDecoration(labelText: 'User Email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email_outlined))), onConfirm: () async {if (inviteEmailController.text.isNotEmpty) {await FirebaseFirestore.instance.collection('users').add({'email': inviteEmailController.text.trim().toLowerCase(), 'role': 'user', 'invitedBy': 'admin', 'createdAt': FieldValue.serverTimestamp()}); Navigator.of(context).pop(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User invited successfully!'), backgroundColor: Colors.green));}});
  }

  // <<< --- इस फंक्शन को Supabase का उपयोग करने के लिए बदल दिया गया है --- >>>
void _showSendPromptDialog() {
    final promptTextController = TextEditingController();
    _showCustomDialog(
      title: 'Send Custom Prompt',
      content: TextField(
        controller: promptTextController,
        decoration: const InputDecoration(labelText: 'Type your prompt here', border: OutlineInputBorder(), prefixIcon: Icon(Icons.message_outlined)),
      ),
      onConfirm: () async {
        if (promptTextController.text.isNotEmpty) {
          final message = promptTextController.text.trim();
          
          try {
            // चरण 1: प्रॉम्प्ट को Firebase में सेव करें (ताकि ऐप उसे पढ़ सके)
            await FirebaseFirestore.instance.collection('notifications').add({
              'message': message,
              'timestamp': FieldValue.serverTimestamp(),
              'active': true,
            });

            // चरण 2: Supabase को सिग्नल भेजें (ताकि नोटिफिकेशन भेजा जा सके)
            await Supabase.instance.client.from('prompts').insert({
              'message': message,
            });

            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Prompt and notification sent!'), backgroundColor: Colors.green));
          
          } catch (e) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red));
          }
        }
      },
    );
  }
  Future<void> _handleLogout() async {
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 2, color: Colors.black26)])),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.downloading, color: Colors.white), onPressed: _exportToCsv, tooltip: 'Export to CSV'),
          IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _handleLogout, tooltip: 'Logout'),
        ],
      ),
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _gradientController,
            builder: (context, child) => Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.deepPurple.shade300, Colors.blue.shade400, Colors.green.shade300], begin: Alignment.topLeft, end: Alignment.bottomRight, stops: [0.0, _gradientController.value, 1.0]))),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.send, color: Colors.white),
                        label: const Text('Send Mood Prompt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.25), padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24), shape: const StadiumBorder(), side: BorderSide(color: Colors.white.withOpacity(0.5)), elevation: 0),
                        onPressed: _showSendPromptDialog,
                      ),
                    ),
                    _buildLatestPromptWidget(),
                    const SizedBox(height: 10),
                    Expanded(child: _buildGroupedResponsesList()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showInviteUserDialog,
        backgroundColor: Colors.white,
        tooltip: 'Invite User',
        child: Icon(Icons.add, color: Colors.deepPurple.shade400),
      ),
    );
  }

  Widget _buildLatestPromptWidget() {
    final stream = FirebaseFirestore.instance.collection('notifications').orderBy('timestamp', descending: true).limit(1).snapshots();
    return StreamBuilder<QuerySnapshot>(stream: stream, builder: (context, snapshot) {if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink(); final prompt = NotificationModel.fromSnapshot(snapshot.data!.docs.first); return Padding(padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), borderRadius: BorderRadius.circular(12)), child: Text('Last Prompt: ${prompt.message}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))));});
  }

  Widget _buildGroupedResponsesList() {
    final stream = FirebaseFirestore.instance.collection('moodResponses').orderBy('timestamp', descending: true).snapshots();
    return StreamBuilder<QuerySnapshot>(stream: stream, builder: (context, snapshot) {if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.white)); if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No mood responses yet.', style: TextStyle(color: Colors.white.withOpacity(0.8)))); final responses = snapshot.data!.docs.map((doc) => MoodResponseModel.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList(); final groupedResponses = groupBy<MoodResponseModel, String>(responses, (response) => DateFormat('yyyy-MM-dd').format(response.timestamp)); final List<Widget> listItems = []; groupedResponses.forEach((dateString, responsesInGroup) {final date = DateTime.parse(dateString); listItems.add(Padding(padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0), child: Text(DateFormat.yMMMMd().format(date), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 1.0, color: Colors.black38)])))); for (final response in responsesInGroup) {final time = DateFormat.jm().format(response.timestamp); listItems.add(Padding(padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.3))), child: ListTile(leading: Text(_getEmoji(response.mood), style: const TextStyle(fontSize: 36)), title: Text(response.email, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 1.0, color: Colors.black45)])), subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${response.mood} at $time', style: TextStyle(color: Colors.white.withOpacity(0.9))), if (response.prompt.isNotEmpty && response.prompt != 'N/A') Padding(padding: const EdgeInsets.only(top: 4.0), child: Text('Prompt: "${response.prompt}"', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.white.withOpacity(0.8))))])))))));}}); return ListView(children: listItems);});
  }
}