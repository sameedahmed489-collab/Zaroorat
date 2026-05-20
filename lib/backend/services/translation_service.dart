import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_keys.dart';

class TranslationService extends ChangeNotifier {
  static final TranslationService _instance = TranslationService._internal();
  factory TranslationService() => _instance;
  TranslationService._internal();

  String _currentLanguage = 'English';
  String _currentCode = 'en';
  
  String get currentLanguage => _currentLanguage;
  String get currentCode => _currentCode;

  // Cache translated strings
  final Map<String, String> _cache = {};

  // ALL supported languages with codes
  final List<Map<String, String>> allLanguages = [
    {'name': 'English', 'code': 'en', 'flag': '🇬🇧', 'native': 'English'},
    {'name': 'Urdu', 'code': 'ur', 'flag': '🇵🇰', 'native': 'اردو'},
    {'name': 'Arabic', 'code': 'ar', 'flag': '🇸🇦', 'native': 'العربية'},
    {'name': 'Hindi', 'code': 'hi', 'flag': '🇮🇳', 'native': 'हिंदी'},
    {'name': 'Punjabi', 'code': 'pa', 'flag': '🇵🇰', 'native': 'ਪੰਜਾਬੀ'},
    {'name': 'French', 'code': 'fr', 'flag': '🇫🇷', 'native': 'Français'},
    {'name': 'Spanish', 'code': 'es', 'flag': '🇪🇸', 'native': 'Español'},
    {'name': 'Chinese', 'code': 'zh', 'flag': '🇨🇳', 'native': '中文'},
    {'name': 'German', 'code': 'de', 'flag': '🇩🇪', 'native': 'Deutsch'},
    {'name': 'Turkish', 'code': 'tr', 'flag': '🇹🇷', 'native': 'Türkçe'},
    {'name': 'Persian', 'code': 'fa', 'flag': '🇮🇷', 'native': 'فارسی'},
    {'name': 'Bengali', 'code': 'bn', 'flag': '🇧🇩', 'native': 'বাংলা'},
    {'name': 'Russian', 'code': 'ru', 'flag': '🇷🇺', 'native': 'Русский'},
    {'name': 'Japanese', 'code': 'ja', 'flag': '🇯🇵', 'native': '日本語'},
    {'name': 'Korean', 'code': 'ko', 'flag': '🇰🇷', 'native': '한국어'},
    {'name': 'Indonesian', 'code': 'id', 'flag': '🇮🇩', 'native': 'Bahasa'},
    {'name': 'Malay', 'code': 'ms', 'flag': '🇲🇾', 'native': 'Melayu'},
    {'name': 'Swahili', 'code': 'sw', 'flag': '🇰🇪', 'native': 'Kiswahili'},
    {'name': 'Italian', 'code': 'it', 'flag': '🇮🇹', 'native': 'Italiano'},
    {'name': 'Portuguese', 'code': 'pt', 'flag': '🇧🇷', 'native': 'Português'},
  ];

  Future<String> translate(String text) async {
    if (_currentCode == 'en') return text;
    if (text.trim().isEmpty) return text;

    String cacheKey = '$text||$_currentCode';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    try {
      final response = await http.post(
        Uri.parse(
          'https://translation.googleapis.com/language/translate/v2?key=${ApiKeys.googleCloud}'
        ),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'q': text,
          'source': 'en',
          'target': _currentCode,
          'format': 'text',
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final translated = data['data']['translations'][0]['translatedText'] as String;
        _cache[cacheKey] = translated;
        return translated;
      } else {
        debugPrint('TRANSLATION API ERROR for "$text": Status ${response.statusCode}, Body: ${response.body}');
      }
    } catch (e) {
      debugPrint('TRANSLATION EXCEPTION for "$text": $e');
    }
    return text;
  }

  Future<List<String>> translateBatch(List<String> texts) async {
    if (_currentCode == 'en') return texts;
    
    List<String> results = [];
    List<String> toTranslate = [];
    List<int> indices = [];
    
    for (int i = 0; i < texts.length; i++) {
      String cacheKey = '${texts[i]}||$_currentCode';
      if (_cache.containsKey(cacheKey)) {
        results.add(_cache[cacheKey]!);
      } else {
        results.add(texts[i]);
        toTranslate.add(texts[i]);
        indices.add(i);
      }
    }
    
    if (toTranslate.isEmpty) return results;
    
    try {
      final response = await http.post(
        Uri.parse(
          'https://translation.googleapis.com/language/translate/v2?key=${ApiKeys.googleCloud}'
        ),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'q': toTranslate,
          'source': 'en',
          'target': _currentCode,
          'format': 'text',
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final translations = data['data']['translations'] as List;
        
        for (int i = 0; i < translations.length; i++) {
          String translated = translations[i]['translatedText'];
          results[indices[i]] = translated;
          String cacheKey = '${toTranslate[i]}||$_currentCode';
          _cache[cacheKey] = translated;
        }
      } else {
        debugPrint('BATCH TRANSLATION API ERROR: Status ${response.statusCode}, Body: ${response.body}');
      }
    } catch (e) {
      debugPrint('BATCH TRANSLATION EXCEPTION: $e');
    }
    
    return results;
  }

  Future<void> changeLanguage(String name, String code) async {
    _currentLanguage = name;
    _currentCode = code;
    // Don't clear cache completely so switching back is instant
    notifyListeners();
  }
}
