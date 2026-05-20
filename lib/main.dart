import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'app_theme.dart';
import 'config/api_keys.dart';
import 'backend/services/translation_service.dart';
import 'database/firebase_service.dart';
import 'firebase_options.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/splash_provider.dart';
import 'app_router.dart';
import 'frontend/screens/chat_screen.dart';
import 'frontend/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ApiKeys.validate(); // ← crash early on bad/missing keys
  if (kIsWeb) {
    usePathUrlStrategy();
  }
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    // Firebase already initialized (e.g. hot restart) — safe to ignore
    debugPrint('Firebase init skipped: $e');
  }
  await ChatScreen.loadConversations();
  FirebaseService.seedProvidersIfEmpty(); // seed mock providers if Firestore empty

  // Google Sign-In SDK init is now handled in AuthService constructor.
  /*
  if (!kIsWeb) {
    try {
      await GoogleSignIn.instance.initialize();
    } catch (e) {
      debugPrint('Google Sign-In initialization failed: $e');
    }
  }
  */

  runApp(
    ProviderScope(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => TranslationService()),
        ],
        child: const ZarooratApp(),
      ),
    ),
  );
}

class ZarooratApp extends ConsumerWidget {
  const ZarooratApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final lang = ref.watch(languageProvider);
    final router = ref.watch(routerProvider);
    final authNotifier = ref.watch(authNotifierProvider);
    final showSplash = ref.watch(splashProvider);

    return MaterialApp.router(
      title: 'Zaroorat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final mainContent = !authNotifier.isAuthChecked
            ? Container(
                color: const Color(0xFF131313),
                child: const Scaffold(
                  backgroundColor: Color(0xFF131313),
                  body: Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFA3E635),
                      strokeWidth: 4.0,
                    ),
                  ),
                ),
              )
            : child!;

        return Directionality(
          textDirection: lang == 'Urdu' ? TextDirection.rtl : TextDirection.ltr,
          child: Stack(
            children: [
              Container(
                color: Colors.black,
                child: mainContent,
              ),
              if (showSplash)
                const Positioned.fill(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: SplashScreen(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
