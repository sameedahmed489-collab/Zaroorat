import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../widgets/provider_avatar.dart';
import '../widgets/translated_text.dart';
import 'conversation_screen.dart';
import '../utils/responsive.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ChatScreen extends StatefulWidget {
  final bool isUrdu;

  const ChatScreen({super.key, this.isUrdu = false});

  @override
  State<ChatScreen> createState() => _ChatScreenState();

  static final List<Map<String, dynamic>> _conversations = [
    {
      "provider": "Hassan Plumber",
      "lastMessage": "On my way! ETA 15 minutes",
      "time": "11:00 AM",
      "messages": [
        {"sender": "provider", "text": "On my way! ETA 15 minutes", "time": "11:00 AM"}
      ],
      "photoUrl": "https://images.unsplash.com/photo-1581244277943-fe4a9c777189?w=400",
    }
  ];

  static _ChatScreenState? _activeState;
  static bool _hasLoaded = false;

  static Future<void> loadConversations() async {
    if (_hasLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString('zaroorat_conversations');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        _conversations.clear();
        bool needsMigration = false;
        for (final item in decoded) {
          final conv = Map<String, dynamic>.from(item);
          // Migration: permanently remove Ali AC Repair
          if (conv['provider'] == 'Ali AC Repair') {
            needsMigration = true;
            continue;
          }
          _conversations.add(conv);
        }
        if (needsMigration) {
          await saveConversations();
        }
      } else {
        await saveConversations();
      }
      _hasLoaded = true;
      _activeState?._updateState();
    } catch (e) {
      debugPrint('Error loading conversations: $e');
    }
  }

  static Future<void> saveConversations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonStr = jsonEncode(_conversations);
      await prefs.setString('zaroorat_conversations', jsonStr);
    } catch (e) {
      debugPrint('Error saving conversations: $e');
    }
  }

  static void addConversation(Map<String, dynamic> conv) {
    if (!_hasLoaded) {
      loadConversations().then((_) => addConversation(conv));
      return;
    }
    final exists = _conversations.any((c) => c['provider'] == conv['provider']);
    if (!exists) {
      _conversations.insert(0, conv);
      saveConversations();
      _activeState?._updateState();
    }
  }

  static void updateMessages(String providerName, List<Map<String, String>> newMessages, String lastMessage, String time, {String? photoUrl}) {
    if (!_hasLoaded) {
      loadConversations().then((_) => updateMessages(providerName, newMessages, lastMessage, time, photoUrl: photoUrl));
      return;
    }
    final index = _conversations.indexWhere((c) => c['provider'] == providerName);
    if (index != -1) {
      _conversations[index] = {
        ..._conversations[index],
        'lastMessage': lastMessage,
        'time': time,
        'messages': newMessages,
      };
    } else {
      _conversations.insert(0, {
        'provider': providerName,
        'lastMessage': lastMessage,
        'time': time,
        'messages': newMessages,
        'photoUrl': photoUrl,
      });
    }
    saveConversations();
    _activeState?._updateState();
  }
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  void initState() {
    super.initState();
    ChatScreen._activeState = this;
    ChatScreen.loadConversations();
  }

  @override
  void dispose() {
    if (ChatScreen._activeState == this) {
      ChatScreen._activeState = null;
    }
    super.dispose();
  }

  void _updateState() {
    if (mounted) {
      setState(() {});
    }
  }

  void _showDeleteSheet(BuildContext context, int index) {
    final conv = ChatScreen._conversations[index];
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: [
                  ProviderAvatar(
                    name: conv['provider'].toString(),
                    photoUrl: conv['photoUrl']?.toString(),
                    radius: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    conv['provider'].toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 24),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text(
                'Delete Chat',
                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
              ),
              onTap: () {
                // Use sheetContext (bottom sheet's own context) to pop correctly
                Navigator.pop(sheetContext);
                setState(() {
                  ChatScreen._conversations.removeAt(index);
                });
                ChatScreen.saveConversations();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Chat deleted'),
                    backgroundColor: Colors.redAccent,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel_outlined, color: Colors.white54),
              title: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white54),
              ),
              onTap: () => Navigator.pop(sheetContext),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conversations = ChatScreen._conversations;

    if (conversations.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.chat_bubble_outline,
                  size: 64, color: Colors.white.withOpacity(0.2)),
              const SizedBox(height: 16),
              const TranslatedText(
                'No messages yet',
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: conversations.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final conv = conversations[index];
          return GestureDetector(
            onLongPress: () => _showDeleteSheet(context, index),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              leading: ProviderAvatar(
                name: conv['provider'].toString(),
                photoUrl: conv['photoUrl']?.toString(),
                radius: 25,
              ),
              title: TranslatedText(
                conv['provider'].toString(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: Responsive.fontSize(context, 16),
                ),
              ),
              subtitle: TranslatedText(
                conv['lastMessage'].toString(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: Responsive.fontSize(context, 14),
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    conv['time'].toString(),
                    style: TextStyle(color: AppColors.textMuted, fontSize: Responsive.fontSize(context, 12)),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.more_vert, size: 16, color: AppColors.textMuted),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ConversationScreen(
                      providerName: conv['provider'].toString(),
                      messages: List<Map<String, String>>.from(
                        (conv['messages'] as List).map(
                          (m) => Map<String, String>.from(m as Map),
                        ),
                      ),
                      isUrdu: widget.isUrdu,
                      photoUrl: conv['photoUrl']?.toString(),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
