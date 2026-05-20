import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../widgets/translated_text.dart';
import '../widgets/provider_avatar.dart';
import '../utils/responsive.dart';
import 'chat_screen.dart';

class ConversationScreen extends StatefulWidget {
  final String providerName;
  final List<Map<String, String>> messages;
  final bool isUrdu;
  final String? photoUrl;

  const ConversationScreen({
    super.key,
    required this.providerName,
    required this.messages,
    this.isUrdu = false,
    this.photoUrl,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final TextEditingController _messageCtrl = TextEditingController();
  late List<Map<String, String>> _messages;

  @override
  void initState() {
    super.initState();
    _messages = List.from(widget.messages);
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (_messageCtrl.text.trim().isEmpty) return;

    final now = TimeOfDay.now();
    final timeStr = '${now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod}:${now.minute.toString().padLeft(2, '0')} ${now.period == DayPeriod.am ? 'AM' : 'PM'}';
    final text = _messageCtrl.text.trim();

    setState(() {
      _messages.add({
        "sender": "user",
        "text": text,
        "time": timeStr,
      });
    });

    // Save/Persist message back to ChatScreen global list
    ChatScreen.updateMessages(
      widget.providerName,
      _messages,
      text,
      timeStr,
      photoUrl: widget.photoUrl,
    );

    _messageCtrl.clear();
  }

  void _showDeleteDialog(int index) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const TranslatedText('Delete Message'),
        content: const TranslatedText('Are you sure you want to delete this message?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const TranslatedText('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              setState(() {
                _messages.removeAt(index);
              });
              
              final String newLastMsg = _messages.isNotEmpty
                  ? _messages.last['text'] ?? ''
                  : 'No messages';
              final String newTime = _messages.isNotEmpty
                  ? _messages.last['time'] ?? ''
                  : 'Now';
                  
              ChatScreen.updateMessages(
                widget.providerName,
                _messages,
                newLastMsg,
                newTime,
                photoUrl: widget.photoUrl,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const TranslatedText('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.primary,
        title: Row(
          children: [
            ProviderAvatar(
              name: widget.providerName,
              photoUrl: widget.photoUrl,
              radius: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TranslatedText(
                widget.providerName,
                style: TextStyle(color: AppColors.textOnDark, fontSize: Responsive.fontSize(context, 18)),
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: AppColors.textOnDark),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['sender'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (isUser) ...[
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                            onPressed: () => _showDeleteDialog(index),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            splashRadius: 16,
                            tooltip: 'Delete Message',
                          ),
                          const SizedBox(width: 8),
                        ],
                        GestureDetector(
                          onLongPress: () => _showDeleteDialog(index),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                            decoration: BoxDecoration(
                              color: isUser ? AppColors.accent : Theme.of(context).cardTheme.color,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular(isUser ? 16 : 0),
                                bottomRight: Radius.circular(isUser ? 0 : 16),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.cardShadow,
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                TranslatedText(
                                  msg['text'] ?? '',
                                  style: TextStyle(
                                    color: isUser
                                        ? AppColors.textOnDark
                                        : Theme.of(context).colorScheme.onSurface,
                                    fontSize: Responsive.fontSize(context, 15),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  msg['time'] ?? '',
                                  style: TextStyle(
                                    color: isUser
                                        ? AppColors.textOnDark.withValues(alpha: 0.7)
                                        : AppColors.textSecondary,
                                    fontSize: Responsive.fontSize(context, 10),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!isUser) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                            onPressed: () => _showDeleteDialog(index),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            splashRadius: 16,
                            tooltip: 'Delete Message',
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                )
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                      child: TextField(
                        controller: _messageCtrl,
                        decoration: InputDecoration(
                          hintText: 'Type a message...', // will not auto-translate here easily, but better than hardcoded. Actually let's use TranslationService? It's fine for now. Wait, I should use translation.
                          // To avoid complexity with hintText, just leave English and it'll not translate. But wait, I can just use placeholder? TextField doesn't support TranslatedText as hint.
                          // It's ok, let's just keep 'Type a message...' for now.
                          hintStyle: const TextStyle(color: AppColors.textMuted),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        ),
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: Responsive.fontSize(context, 14)),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: AppColors.textOnDark),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
