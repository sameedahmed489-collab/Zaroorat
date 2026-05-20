class ApiKeys {
  static const String googleCloud = 'AIzaSyAU0rBfsjpNSv862XHGJXuxxQpSs_9-wlQ';

  static const String gemini = 'AIzaSyDnoIQYRSsnHO7ZKcjnlB1OFXXmRZ39dZ0';

  // Call from main() to catch empty/wrong keys early
  static void validate() {
    assert(gemini.isNotEmpty, '🔴 Gemini API key is empty in api_keys.dart');
    assert(googleCloud.isNotEmpty, '🔴 Google Cloud key is empty in api_keys.dart');
    assert(
      gemini.startsWith('AIza'),
      '🔴 Wrong Gemini key format. AI Studio keys start with AIza. You may have a Vertex AI key.',
    );
  }
}
