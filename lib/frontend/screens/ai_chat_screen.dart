import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../backend/services/gemini_service.dart';
import '../../database/firebase_service.dart';
import 'provider_detail_screen.dart';
import 'package:provider/provider.dart' as provider;
import '../utils/responsive.dart';
import '../../backend/services/translation_service.dart';
import '../widgets/provider_card.dart';
import '../widgets/translated_text.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen>
    with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_AiMessage> _messages = [];
  bool _isLoading = false;
  final GeminiService _gemini = GeminiService();

  // Quick suggestion chips
  static const _suggestions = [
    'Mujhe AC repair chahiye kal subah',
    'Plumber urgently needed Karachi',
    'Electrician for wiring issue',
    'Find tutor in Clifton',
  ];

  @override
  void initState() {
    super.initState();
    _addWelcomeMessage();
  }

  void _addWelcomeMessage() {
    _messages.add(_AiMessage(text: "👋 Hi! I'm Zaroorat AI. Tell me what service you need and I'll find the best worker near you instantly!", isUser: false));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _sendMessage([String? quickText]) async {
    final text = quickText ?? _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    _controller.clear();
    setState(() {
      _messages.add(_AiMessage(text: text, isUser: true));
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final translationService = provider.Provider.of<TranslationService>(context, listen: false);
      final currentLang = translationService.currentLanguage;
      final langInstruction = 'Reply ONLY in $currentLang. Be friendly like WhatsApp.';

      final combinedPrompt = '''
You are "Zaroorat AI" for Pakistan — KARACHI city only.
Only recommend providers in Karachi. Reject requests for other cities.
$langInstruction

The user said: "$text"

Step 1: Reply naturally (1-2 short sentences max, conversational).
Step 2: On a new line write exactly: SERVICE_TYPE: <detected service or NONE>

Example:
Bilkul! Main aap ke liye electrician dhoondta hoon. 😊
SERVICE_TYPE: Electrician
''';

      // Call parseUserRequest first!
      final intent = await _gemini.parseUserRequest(text);

      final raw = await _gemini.chat(text, systemPrompt: combinedPrompt);

      // ── Parse AI response ──────────────────────────────────────────
      String aiReply = raw;
      String? serviceType;

      final lines = raw.split('\n');
      final serviceLineIdx = lines.indexWhere(
        (l) => l.trim().toUpperCase().startsWith('SERVICE_TYPE:'),
      );

      if (serviceLineIdx != -1) {
        final svcLine = lines[serviceLineIdx]
            .replaceFirst(RegExp(r'SERVICE_TYPE:', caseSensitive: false), '')
            .trim();
        if (svcLine != 'NONE' && svcLine.isNotEmpty) serviceType = svcLine;
        aiReply = lines.sublist(0, serviceLineIdx).join('\n').trim();
      } else {
        // Gemini didn't follow format — keyword match on the original user text
        const knownServices = [
          'carpenter', 'plumber', 'electrician', 'ac repair', 'tutor',
          'painter', 'mechanic', 'beautician', 'driver', 'cleaner',
        ];
        final lowerText = text.toLowerCase();
        for (final s in knownServices) {
          if (lowerText.contains(s)) {
            serviceType = s;
            break;
          }
        }
        aiReply = raw;
      }

      debugPrint('🔍 Detected serviceType: $serviceType');

      // Fallback: use Gemini intent if still null
      if (serviceType == null && intent.serviceType != 'General' && intent.serviceType.toLowerCase() != 'none') {
        serviceType = intent.serviceType;
      }

      List<Map<String, dynamic>>? providers;
      if (serviceType != null) {
        final results = await FirebaseService.searchProviders(
          serviceType,
          city: 'Karachi',
        );
        if (results.isNotEmpty) {
          results.sort((a, b) => (b['rating'] ?? 0.0).compareTo(a['rating'] ?? 0.0));
          providers = results.take(2).toList();
        }
      }

      if (mounted) {
        setState(() {
          _messages.add(_AiMessage(
            text: aiReply,
            isUser: false,
            providers: providers,
            intentService: intent.serviceType,
            confidence: intent.confidence,
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('AI ERROR: $e'); // Check console for real error
      if (mounted) {
        setState(() {
          _messages.add(_AiMessage(
            text: "Sorry, abhi connection mein thodi mushkil hai. Dobara try karein! 🙏",
            isUser: false,
          ));
          _isLoading = false;
        });
      }
    }
  }

  /// Direct raw API test — bypasses all app logic so you see the exact error
  Future<void> _testGeminiDirectly() async {
    setState(() => _isLoading = true);
    try {
      final result = await _gemini.chat('Say hello in one word');
      if (mounted) {
        setState(() {
          _messages.add(_AiMessage(
            text: '🧪 API TEST RESULT:\n$result',
            isUser: false,
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(_AiMessage(
            text: '🧪 API TEST FAILED:\n$e',
            isUser: false,
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF8F9FA);
    final surfaceColor = isDark ? const Color(0xFF1C1C1E) : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      appBar: _buildAppBar(isDark),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) => _ChatBubble(
                      message: _messages[index],
                      isDark: isDark,
                    ),
                  ),
          ),
          if (_isLoading) _buildTypingIndicator(isDark),
          _buildSuggestions(isDark),
          _buildInputBar(isDark, surfaceColor),
        ],
      ),
    );
  }

  void _showDisputeDialog(bool isDark) {
    final disputeController = TextEditingController();
    bool dialogLoading = false;
    String? resolution;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Icon(Icons.gavel_rounded, color: Color(0xFF6C63FF)),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'File a Dispute',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (resolution == null) ...[
                      const Text(
                        'Explain your issue with the service provider below. Zaroorat AI will analyze it immediately.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: disputeController,
                        maxLines: 4,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          hintText: 'Describe what went wrong...',
                          hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                          fillColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                    ] else ...[
                      const Text(
                        'AI Dispute Resolution:',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6C63FF), fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          resolution!,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                if (resolution == null) ...[
                  TextButton(
                    onPressed: dialogLoading ? null : () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                  ),
                  ElevatedButton(
                    onPressed: dialogLoading
                        ? null
                        : () async {
                            final complaint = disputeController.text.trim();
                            if (complaint.isEmpty) return;

                            setDialogState(() {
                              dialogLoading = true;
                            });

                            try {
                              final res = await _gemini.handleDispute(complaint);
                              setDialogState(() {
                                resolution = res;
                                dialogLoading = false;
                              });
                            } catch (e) {
                              setDialogState(() {
                                resolution = "Error processing dispute. Please try again later.";
                                dialogLoading = false;
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: dialogLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Submit to AI', style: TextStyle(color: Colors.white)),
                  ),
                ] else ...[
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Close', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  AppBar _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
      elevation: 0.5,
      shadowColor: Colors.black12,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : Colors.black87, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TranslatedText('Zaroorat AI',
                  style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: Responsive.fontSize(context, 15))),
              Row(children: [
                Container(
                    width: 6, height: 6,
                    decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                const SizedBox(width: 4),
                TranslatedText('Online',
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black45,
                        fontSize: Responsive.fontSize(context, 11))),
              ]),
            ],
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.bug_report, color: Colors.white70),
          tooltip: 'Test Gemini',
          onPressed: _testGeminiDirectly,
        ),
        IconButton(
          icon: Icon(
            Icons.gavel_rounded,
            color: isDark ? Colors.white70 : Colors.black54,
            size: 22,
          ),
          tooltip: 'File Dispute',
          onPressed: () => _showDisputeDialog(isDark),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF3B82F6)]),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 20),
          const TranslatedText('Zaroorat AI', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TranslatedText('Tell me your needs, I will find a provider!',
              style: TextStyle(color: Colors.grey[500], fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Container(
            width: 28, height: 28,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF3B82F6)]),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2C2E) : Colors.grey[100],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions(bool isDark) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _suggestions.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, i) => GestureDetector(
          onTap: () => _sendMessage(_suggestions[i]),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.4)),
            ),
            child: TranslatedText(
              _suggestions[i],
              style: TextStyle(fontSize: Responsive.fontSize(context, 13), fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar(bool isDark, Color surfaceColor) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12,
          MediaQuery.of(context).padding.bottom + 10),
      color: surfaceColor,
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _controller,
                style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87, fontSize: 15),
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Ask Zaroorat AI...',
                  hintStyle: TextStyle(
                      color: isDark ? Colors.white38 : Colors.black38,
                      fontSize: Responsive.fontSize(context, 15)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _isLoading
              ? const SizedBox(
                  width: 44, height: 44,
                  child: Center(
                    child: SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5,
                            color: Color(0xFF6C63FF))),
                  ),
                )
              : GestureDetector(
                  onTap: _sendMessage,
                  child: Container(
                    width: 44, height: 44,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF3B82F6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
        ],
      ),
    );
  }
}

// ─── Message Model ─────────────────────────────────────────────────────────────

class _AiMessage {
  final String text;
  final bool isUser;
  final List<Map<String, dynamic>>? providers;
  final String? intentService;
  final double? confidence;

  _AiMessage({
    required this.text,
    required this.isUser,
    this.providers,
    this.intentService,
    this.confidence,
  });
}

// ─── Chat Bubble ───────────────────────────────────────────────────────────────

class _ChatBubble extends StatelessWidget {
  final _AiMessage message;
  final bool isDark;

  const _ChatBubble({required this.message, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment:
            message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!message.isUser)
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 4),
              child: Row(children: [
                Container(
                  width: 26, height: 26,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF3B82F6)]),
                  ),
                  child: const Icon(Icons.auto_awesome,
                      color: Colors.white, size: 13),
                ),
                const SizedBox(width: 6),
                Text('Zaroorat AI',
                    style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : Colors.black45,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          Container(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: message.isUser
                  ? const LinearGradient(
                      colors: [Color(0xFF6C63FF), Color(0xFF3B82F6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: message.isUser
                  ? null
                  : (isDark ? const Color(0xFF2C2C2E) : Colors.white),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(message.isUser ? 20 : 4),
                bottomRight: Radius.circular(message.isUser ? 4 : 20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: message.isUser
                ? TranslatedText(
                    message.text,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: Responsive.fontSize(context, 15),
                      height: 1.45,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TranslatedText(
                        message.text,
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black87,
                          fontSize: Responsive.fontSize(context, 15),
                          height: 1.45,
                        ),
                      ),
                      if (message.intentService != null && message.confidence != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.psychology_outlined,
                                size: 12,
                                color: Color(0xFF6C63FF),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Intent: ${message.intentService} • ${(message.confidence! * 100).toInt()}% confidence',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white54 : Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          if (message.providers != null && message.providers!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(children: [
              const SizedBox(width: 4),
              const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
              const SizedBox(width: 4),
              const TranslatedText(
                'TOP RECOMMENDATIONS',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                    color: Colors.grey),
              ),
            ]),
            const SizedBox(height: 10),
            ...message.providers!.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ProviderCard(
                    provider: p,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ProviderDetailScreen(provider: p)),
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

// ─── Typing Dots Animation ─────────────────────────────────────────────────────

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final delay = i / 3;
            final t = ((_ctrl.value - delay) % 1.0 + 1.0) % 1.0;
            final opacity = (t < 0.5 ? t * 2 : (1 - t) * 2).clamp(0.3, 1.0);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: 7, height: 7,
                  decoration: const BoxDecoration(
                    color: Colors.grey, shape: BoxShape.circle),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
