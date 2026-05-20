import 'dart:convert';
import 'dart:math';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/api_keys.dart';

class UserIntent {
  final String serviceType;
  final String location;
  final String timePreference;
  final String budget;
  final String urgency;
  final double confidence;

  UserIntent({
    required this.serviceType,
    required this.location,
    required this.timePreference,
    required this.budget,
    required this.urgency,
    required this.confidence,
  });

  factory UserIntent.fromJson(Map<String, dynamic> json) {
    return UserIntent(
      serviceType: json['service_type'] ?? 'General',
      location: json['location'] ?? 'Unknown',
      timePreference: json['time_preference'] ?? 'ASAP',
      budget: json['budget'] ?? 'medium',
      urgency: json['urgency'] ?? 'medium',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
    );
  }
}

class ProviderRanking {
  final Map<String, dynamic> provider;
  final double finalScore;
  final String rankingReason;
  final String competitiveAdvantage;

  ProviderRanking({
    required this.provider,
    required this.finalScore,
    required this.rankingReason,
    required this.competitiveAdvantage,
  });
}

class GeminiService {
  final GenerativeModel _model;
  final List<String> _trace = [];

  GeminiService()
      : _model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: ApiKeys.gemini,
        );

  void clearTrace() => _trace.clear();
  List<String> get trace => List.unmodifiable(_trace);

  /// Standard conversational chat
  Future<String> chat(String userInput, {String? systemPrompt}) async {
    _addTrace('💬 Step: Engaging in conversational chat...');
    final finalPrompt = systemPrompt ?? '''
Tum "Zaroorat AI" ho — Pakistan ke ghar ke kaam karne walon ki app ka friendly AI assistant.
Tumhara kaam hai users ki madad karna — chahe woh Roman Urdu mein likhen, Urdu mein likhen, ya tota-phota English mein.
Hamisha helpful, polite aur short jawab do (WhatsApp style). Emojis use karo. Casual par professional raho.
Agar user kisi service ki zaroorat bataye (jaise AC, plumber, bijli, saaf karna, parhai, makeup, gaadi) toh unhe guide karo app use karne ke liye.
User ne kaha: "$userInput"
    ''';
    try {
      final response = await _model.generateContent([Content.text(finalPrompt)]);
      final text = response.text;
      if (text == null || text.isEmpty) {
        return '⚠️ Empty response from Gemini';
      }
      return text;
    } catch (e) {
      _addTrace('❌ Chat error: $e');
      return '🔴 GEMINI ERROR: $e'; // ← show real error instead of hiding it
    }
  }

  /// API 6.1/6.2 - Understands natural language and extracts intent.
  Future<UserIntent> parseUserRequest(String userInput) async {
    _addTrace('🤖 Step: Analyzing user request in any language...');
    final prompt = '''
You are an AI assistant for "Zaroorat", a Pakistani home services app used by everyday people — many of whom are NOT highly educated and write in very casual, messy Roman Urdu (Urdu written in English letters), mixed Urdu-English, or broken English.

Your job is to understand WHAT SERVICE the user needs, no matter how badly spelled or informally written the message is.

Here are examples of messy Roman Urdu messages and what they mean:
- "mujhe ek AC ke kaam karne wala chahiye" → AC repair
- "jo nalkon ka kaam karta hai mujhe wo chahiye" → Plumber (nalkon = pipes/taps)
- "mera ac thanda nahi kar raha" → AC repair
- "bijli ka kaam karne wala chahiye" → Electrician
- "bijli wala chahiye abhi" → Electrician
- "nal se pani aa raha nahi" → Plumber
- "nal toot gaya" → Plumber
- "paani band ho gaya" → Plumber
- "bathroom mein paani nahi aa raha" → Plumber
- "gaadi theek karwani hai" → Mechanic
- "car kharab ho gai" → Mechanic
- "engine ki problem hai" → Mechanic
- "darwaza theek karna hai" → Carpenter
- "furniture ka kaam" → Carpenter
- "lakri ka kaam karne wala" → Carpenter
- "paint karwana hai ghar" → Painter
- "rang wala chahiye" → Painter
- "safai chahiye" → Cleaner
- "ghar saaf karna hai" → Cleaner
- "bachon ko parhai karwani hai" → Tutor
- "teacher chahiye maths ka" → Tutor
- "parlour wali chahiye" → Beautician
- "makeup karwana hai" → Beautician
- "mehndi lagwani hai" → Beautician
- "driver chahiye kal" → Driver
- "mujhe car driver chahiye" → Driver

Common Roman Urdu words you MUST understand:
- "chahiye" = need/want
- "wala" / "wali" = person who does something (e.g. "bijli wala" = electrician)
- "kaam" = work/job
- "kharab" = broken/not working
- "theek" / "theek karna" = fix/repair
- "nahi" / "nai" / "ni" = not/no
- "abhi" / "abi" = right now (urgent)
- "kal" = tomorrow
- "aaj" = today
- "subah" = morning
- "shaam" = evening
- "jaldi" = quickly (urgent)
- "zyada" / "zayda" = too much / more
- "sasta" = cheap
- "mehnga" = expensive
- "mujhe" / "muhe" / "mjhe" = I need / for me
- "nal" / "nalon" / "nalkon" / "nalo" = pipe/tap/water connection
- "paani" / "pani" = water
- "bijli" / "bijlee" / "bejli" = electricity
- "gaari" / "gaadi" / "gari" = car/vehicle
- "ghar" = home/house
- "darwaza" = door
- "almaari" / "almari" = cupboard/wardrobe
- "safai" = cleaning
- "rang" = paint/color
- "parhai" = studies/education
- "parlour" / "parlor" = beauty salon

Now analyze this user request:
"""$userInput"""

Extract:
1. service_type: Map to EXACTLY one of: AC repair, Plumber, Electrician, Tutor, Beautician, Driver, Mechanic, Carpenter, Painter, Cleaner. If truly cannot determine, use General.
2. location: Area/city in Pakistan (e.g. G-13, Clifton, DHA, Lahore, Karachi). If unknown, use Unknown.
3. time_preference: e.g. "tomorrow morning", "today evening", "ASAP". Default: ASAP.
4. budget: low / medium / high. Default: medium.
5. urgency: high / medium / low. Default: medium.
6. confidence: 0.0–1.0 how confident you are. If you detected the service type, confidence MUST be at least 0.7.

Return ONLY a raw JSON object (no markdown, no code block, no explanation):
{"service_type": "...", "location": "...", "time_preference": "...", "budget": "...", "urgency": "...", "confidence": 0.0}
    ''';
    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      
      String text = response.text?.trim() ?? '{}';
      if (text.startsWith('```')) {
        final lines = text.split('\n');
        if (lines.first.startsWith('```')) {
          lines.removeAt(0);
        }
        if (lines.isNotEmpty && lines.last.startsWith('```')) {
          lines.removeLast();
        }
        text = lines.join('\n').trim();
      }
      
      final intent = UserIntent.fromJson(jsonDecode(text));
      _addTrace('📍 Intent extracted: ${intent.serviceType} in ${intent.location}');
      return intent;
    } catch (e) {
      _addTrace('❌ Error parsing request: $e');
      return UserIntent(
        serviceType: 'General',
        location: 'Unknown',
        timePreference: 'ASAP',
        budget: 'medium',
        urgency: 'medium',
        confidence: -1.0,
      );
    }
  }

  /// API 6.3 - Ranks providers using a 6-factor scoring system.
  Future<List<ProviderRanking>> rankProviders({
    required List<Map<String, dynamic>> providers,
    required double userLat,
    required double userLng,
    required String urgency,
  }) async {
    if (providers.isEmpty) return [];
    _addTrace('⭐ Step: Ranking ${providers.length} providers using 6-factor AI model...');
    
    List<ProviderRanking> ranked = [];
    for (var p in providers) {
      double rating = (p['rating'] ?? 4.0).toDouble();
      double pLat = (p['lat'] ?? userLat).toDouble();
      double pLng = (p['lng'] ?? userLng).toDouble();
      double dist = sqrt(pow(pLat - userLat, 2) + pow(pLng - userLng, 2)) * 111;
      
      double price = (p['price'] ?? 1000).toDouble();
      double availability = (p['available'] == true) ? 1.0 : 0.0;
      double onTime = (p['onTimeScore'] ?? 80).toDouble() / 100;
      int experience = (p['experience'] ?? 2);

      // Scoring Weights
      double score = (rating / 5 * 0.25) + 
                     (max(0, (15 - dist) / 15) * 0.20) + 
                     (max(0, (5000 - price) / 4000) * 0.15) + 
                     (availability * 0.15) + 
                     (onTime * 0.15) + 
                     (min(10, experience) / 10 * 0.10);
      
      score *= 100;

      // Use AI to generate reason
      final reasonPrompt = 'Explain in 10 words why ${p['name']} is a good choice for ${p['service']} with score ${score.toInt()}/100.';
      final reasonResp = await _model.generateContent([Content.text(reasonPrompt)]);

      ranked.add(ProviderRanking(
        provider: p,
        finalScore: score,
        rankingReason: reasonResp.text?.trim() ?? 'Top choice for quality home services.',
        competitiveAdvantage: dist < 3 ? 'Closest to your location' : 'Highly experienced professional',
      ));
    }
    ranked.sort((a, b) => b.finalScore.compareTo(a.finalScore));
    _addTrace('✅ Ranking complete. Top choice: ${ranked.first.provider['name']}');
    return ranked;
  }

  /// API 6.4 - Calculates dynamic pricing based on factors.
  Future<Map<String, int>> calculateDynamicPrice({
    required int basePrice,
    required double distanceKm,
    required bool isUrgent,
    required bool isPeakHour,
  }) async {
    _addTrace('💰 Step: Calculating dynamic price with AI logic...');
    int distanceFee = (distanceKm * 50).toInt();
    int urgencyFee = isUrgent ? 300 : 0;
    int peakFee = isPeakHour ? 200 : 0;
    int total = basePrice + distanceFee + urgencyFee + peakFee;

    _addTrace('💵 Total calculated: Rs. $total');
    return {
      'base': basePrice,
      'distance': distanceFee,
      'urgency': urgencyFee,
      'peak': peakFee,
      'total': total,
    };
  }

  /// API 6.5 - Handles customer disputes using AI fairness logic.
  Future<String> handleDispute(String complaint) async {
    _addTrace('⚖️ Step: AI Dispute Manager reviewing complaint...');
    final prompt = 'Act as a fair dispute manager for Zaroorat app. Resolve this complaint: "$complaint". Provide a fair resolution in 2 sentences.';
    final response = await _model.generateContent([Content.text(prompt)]);
    return response.text ?? 'Our support team will review this manually.';
  }

  /// API 6.7 - Generates a friendly booking confirmation message.
  Future<String> generateConfirmationMessage(String providerName, String service) async {
    final prompt = 'Generate a friendly 1-sentence booking confirmation for $service with $providerName in a mix of English and Urdu (Roman Urdu).';
    final response = await _model.generateContent([Content.text(prompt)]);
    return response.text ?? 'Aapki booking confirmed hai!';
  }

  /// API 6.8 / API 7 - Translates text to any language.
  Future<String> translateText(String text, String targetLanguage) async {
    if (targetLanguage == 'English') return text;
    final prompt = 'Translate this to $targetLanguage. Return ONLY translated text: "$text"';
    final response = await _model.generateContent([Content.text(prompt)]);
    return response.text ?? text;
  }

  void _addTrace(String step) => _trace.add(step);
}
