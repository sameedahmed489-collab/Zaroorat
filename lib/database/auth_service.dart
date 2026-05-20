import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '1097635867214-7vlhl8ibmcismkboe08atuq96paaqfu2.apps.googleusercontent.com',
  );

  String? _lastErrorMessage;
  bool _isLocalGuest = false;

  Future<void> init() async {
    await _loadLocalGuestStatus();
  }

  Future<void> _loadLocalGuestStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedGuest = prefs.getBool('zaroorat_is_local_guest') ?? false;
      if (savedGuest) {
        _setLocalGuest(true);
      }
    } catch (e) {
      debugPrint('Error loading guest status: $e');
    }
  }

  Future<void> _saveLocalGuestStatus(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('zaroorat_is_local_guest', value);
    } catch (e) {
      debugPrint('Error saving guest status: $e');
    }
  }

  User? get currentUser => _auth.currentUser;
  Stream<User?> get user => _auth.authStateChanges();
  Stream<User?> get authStateChanges => user;
  String? get lastErrorMessage => _lastErrorMessage;
  bool get isLocalGuest => _isLocalGuest;
  bool get isAuthenticated => currentUser != null || _isLocalGuest;
  bool get isLoggedIn => isAuthenticated;
  String get userId => currentUser?.uid ?? 'local_guest';
  String get userName => currentUser?.displayName ?? 'Guest User';
  String get userEmail => currentUser?.email ?? '';

  Future<bool> signInWithGoogle() async {
    _lastErrorMessage = null;
    try {
      if (kIsWeb) {
        // Use redirect on web — avoids sessionStorage partitioning issues
        // with Flutter's dev Chrome (--bwsi flag breaks popup auth state)
        final googleProvider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters({'prompt': 'select_account'});
        final userCredential = await _auth.signInWithPopup(googleProvider);
        await _syncUserDataSafely(userCredential.user);
        _setLocalGuest(false);
        return userCredential.user != null;
      }

      // Native (Android/iOS)
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return false;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      await _syncUserDataSafely(userCredential.user);
      _setLocalGuest(false);
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-blocked') {
        _lastErrorMessage =
            'Popup was blocked by your browser. Please allow popups for this site and try again.';
        return false;
      }
      if (e.code == 'popup-closed-by-user') {
        _lastErrorMessage = 'Sign-in popup was closed before completing login.';
        return false;
      }
      _lastErrorMessage = _friendlyFirebaseMessage(e);
      debugPrint('Google Sign-In Firebase error: $e');
      return _fallbackToLocalGuestIfFirebaseIsUnconfigured(e);
    } catch (e) {
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('sign_in_canceled') || errorStr.contains('canceled')) {
        _lastErrorMessage = 'Google sign-in cancelled.';
      } else {
        _lastErrorMessage = 'Google sign-in failed. Check Google provider setup and try again.';
      }
      debugPrint('Google Sign-In error: $e');
      return _fallbackToLocalGuestIfFirebaseIsUnconfigured(e);
    }
  }

  Future<bool> signInWithFacebook() async {
    _lastErrorMessage = null;
    try {
      if (kIsWeb) {
        // Use redirect on web — avoids Facebook domain whitelist errors with popups
        await _auth.signInWithRedirect(FacebookAuthProvider());
        // The page will redirect; result is handled in handlePendingRedirect()
        return false; // Return value doesn't matter — page navigates away
      }

      final result = await FacebookAuth.instance.login();
      if (result.status != LoginStatus.success || result.accessToken == null) {
        _lastErrorMessage = result.status == LoginStatus.cancelled
            ? 'Facebook sign-in cancelled.'
            : (result.message?.isNotEmpty == true
                  ? result.message
                  : 'Facebook sign-in failed. Verify provider configuration.');
        return false;
      }

      final credential = FacebookAuthProvider.credential(
        result.accessToken!.tokenString,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      await _syncUserDataSafely(userCredential.user);
      _setLocalGuest(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _lastErrorMessage = _friendlyFirebaseMessage(e);
      debugPrint('Facebook Sign-In Firebase error: $e');
      return _fallbackToLocalGuestIfFirebaseIsUnconfigured(e);
    } catch (e) {
      _lastErrorMessage = _friendlyGenericAuthMessage(
        e,
        'Facebook sign-in failed. Please try again.',
      );
      debugPrint('Facebook Sign-In error: $e');
      return _fallbackToLocalGuestIfFirebaseIsUnconfigured(e);
    }
  }

  /// Called on app startup to handle a pending Facebook (or any) redirect result.
  /// Firebase stores the auth result after the user returns from Facebook's page.
  Future<bool> handlePendingRedirect() async {
    if (!kIsWeb) return false;
    try {
      final result = await _auth.getRedirectResult();
      if (result.user != null) {
        await _syncUserDataSafely(result.user);
        _setLocalGuest(false);
        debugPrint('Redirect sign-in succeeded: ${result.user?.email}');
        return true;
      }
    } on FirebaseAuthException catch (e) {
      _lastErrorMessage = _friendlyFirebaseMessage(e);
      debugPrint('Redirect sign-in Firebase error: $e');
    } catch (e) {
      debugPrint('Redirect sign-in error: $e');
    }
    return _auth.currentUser != null;
  }

  Future<bool> signInWithEmail(String email, String password) async {
    _lastErrorMessage = null;
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _syncUserDataSafely(credential.user);
      _setLocalGuest(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _lastErrorMessage = _friendlyFirebaseMessage(e);
      return false;
    } catch (e) {
      _lastErrorMessage = 'Email sign-in failed. Please try again.';
      return false;
    }
  }

  Future<bool> signUpWithEmail(String email, String password) async {
    _lastErrorMessage = null;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _syncUserDataSafely(credential.user);
      _setLocalGuest(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _lastErrorMessage = _friendlyFirebaseMessage(e);
      return false;
    } catch (e) {
      _lastErrorMessage = 'Email sign-up failed. Please try again.';
      return false;
    }
  }

  Future<bool> signInAnonymously() async {
    _lastErrorMessage = null;
    try {
      final credential = await _auth.signInAnonymously();
      await _syncUserDataSafely(credential.user);
      _setLocalGuest(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _lastErrorMessage = _friendlyFirebaseMessage(e);
      debugPrint('Anonymous Sign-In Firebase error: $e');
      return _fallbackToLocalGuestIfFirebaseIsUnconfigured(e);
    } catch (e) {
      _lastErrorMessage = _friendlyGenericAuthMessage(
        e,
        'Guest login failed. Please try again.',
      );
      debugPrint('Anonymous Sign-In error: $e');
      return _fallbackToLocalGuestIfFirebaseIsUnconfigured(e);
    }
  }

  Future<void> signOut() async {
    _setLocalGuest(false);
    try {
      if (!kIsWeb) {
        try {
          await _googleSignIn.signOut();
        } catch (e) {
          debugPrint('Google Sign-out suppressed: $e');
        }
        try {
          await FacebookAuth.instance.logOut();
        } catch (e) {
          debugPrint('Facebook Sign-out suppressed: $e');
        }
      }
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
    }
  }

  void _setLocalGuest(bool value) {
    if (_isLocalGuest == value) return;
    _isLocalGuest = value;
    notifyListeners();
    _saveLocalGuestStatus(value);
  }

  bool _fallbackToLocalGuestIfFirebaseIsUnconfigured(Object error) {
    if (!_canUseLocalGuestFallback(error)) return false;
    _lastErrorMessage = null;
    _setLocalGuest(true);
    return true;
  }

  Future<void> _syncUserDataSafely(User? user) async {
    if (user == null) return;
    try {
      await FirebaseService.saveUserProfile(user.uid, {
        'uid': user.uid,
        'email': user.email,
        'name': user.displayName ?? 'Zaroorat User',
        'photoUrl': user.photoURL,
        'lastSeen': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('User profile sync failed after sign-in: $e');
    }
  }

  String _friendlyFirebaseMessage(FirebaseAuthException e) {
    final raw = '${e.code} ${e.message ?? ''}'.toLowerCase();
    if (raw.contains('configuration_not_found')) {
      return 'Firebase Authentication is not configured. Enable Auth providers in Firebase Console.';
    }
    switch (e.code) {
      case 'operation-not-allowed':
        return 'This login method is not enabled in Firebase Auth console.';
      case 'invalid-credential':
        return 'Invalid credentials received from provider.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method.';
      case 'popup-closed-by-user':
        return 'Sign-in popup was closed before completing login.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection and try again.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }

  String _friendlyGenericAuthMessage(Object error, String fallback) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('configuration_not_found')) {
      return 'Firebase Authentication is not configured. Enable Auth providers in Firebase Console.';
    }
    return fallback;
  }

  bool _canUseLocalGuestFallback(Object error) {
    final raw = error.toString().toLowerCase();
    return raw.contains('configuration_not_found') ||
        raw.contains('auth/configuration-not-found') ||
        raw.contains('operation-not-allowed') ||
        raw.contains('auth/operation-not-allowed') ||
        raw.contains('network-request-failed') ||
        raw.contains('auth/network-request-failed') ||
        raw.contains('unavailable');
  }
}
