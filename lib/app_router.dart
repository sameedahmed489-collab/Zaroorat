import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'frontend/screens/home_screen.dart';
import 'frontend/screens/antigravity_orchestrator_screen.dart';
import 'frontend/screens/bookings_screen.dart';
import 'frontend/screens/chat_screen.dart';
import 'frontend/screens/profile_screen.dart';
import 'frontend/screens/login_screen.dart';
import 'frontend/screens/settings_screen.dart';
import 'main_scaffold.dart';
import 'providers/auth_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      if (!authNotifier.isAuthChecked) return null;

      final isLoggedIn = authNotifier.isAuthenticated;
      final isLoggingIn = state.matchedLocation == '/login';

      if (authNotifier.isResolvingRedirect && !isLoggedIn) return null;
      if (!isLoggedIn && !isLoggingIn) return '/login';
      if (isLoggedIn && isLoggingIn) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(
            path: '/bookings',
            builder: (context, state) =>
                BookingsScreen(onFindServices: () => context.go('/')),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/messages',
            builder: (context, state) => const ChatScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/ai-chat',
            builder: (context, state) => const AntigravityOrchestratorScreen(),
          ),
        ],
      ),
    ],
  );
});
