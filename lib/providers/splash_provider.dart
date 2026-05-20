import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifier to manage whether the premium splash screen is active on startup
class SplashNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void completeSplash() {
    state = false;
  }
}

/// Provider to watch/read the splash screen active state
final splashProvider = NotifierProvider<SplashNotifier, bool>(() {
  return SplashNotifier();
});
