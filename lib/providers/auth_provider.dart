import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  final service = AuthService();
  ref.onDispose(service.dispose);
  return service;
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).user;
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).value;
});

class AuthNotifier extends ChangeNotifier {
  final AuthService _authService;
  late final StreamSubscription<User?> _authSubscription;

  User? _user;
  bool _isLocalGuest = false;
  bool _isResolvingRedirect = kIsWeb;
  bool _isAuthChecked = false;

  AuthNotifier(this._authService) {
    _user = _authService.currentUser;
    _isLocalGuest = _authService.isLocalGuest;
    _authService.addListener(_syncLocalGuest);
    _authSubscription = _authService.user.listen((user) {
      _user = user;
      _isAuthChecked = true;
      notifyListeners();
    });

    _init();
  }

  bool get isAuthChecked => _isAuthChecked;

  Future<void> _init() async {
    await _authService.init();
    _isLocalGuest = _authService.isLocalGuest;
    await _resolvePendingRedirect();
    _isAuthChecked = true;
    notifyListeners();
  }

  User? get user => _user;
  bool get isAuthenticated =>
      (_user != null && _authService.currentUser != null) || _isLocalGuest;
  bool get isLocalGuest => _isLocalGuest;
  bool get isResolvingRedirect => _isResolvingRedirect;

  Future<void> _resolvePendingRedirect() async {
    if (!kIsWeb) {
      _isResolvingRedirect = false;
      return;
    }

    await _authService.handlePendingRedirect();
    _user = _authService.currentUser ?? _user;
    _isLocalGuest = _authService.isLocalGuest;
    _isResolvingRedirect = false;
    notifyListeners();
  }

  void _syncLocalGuest() {
    final nextValue = _authService.isLocalGuest;
    if (_isLocalGuest == nextValue) return;
    _isLocalGuest = nextValue;
    notifyListeners();
  }

  @override
  void dispose() {
    _authService.removeListener(_syncLocalGuest);
    _authSubscription.cancel();
    super.dispose();
  }
}

final authNotifierProvider = Provider<AuthNotifier>((ref) {
  final authService = ref.watch(authServiceProvider);
  final notifier = AuthNotifier(authService);
  ref.onDispose(notifier.dispose);
  return notifier;
});
