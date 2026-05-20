import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Platform not supported');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAEcJyvBOfHJd4rXhAvQk-NHn8YU_YqBxk',
    appId: '1:1097635867214:web:02a422cf684cf8448eb11f',
    messagingSenderId: '1097635867214',
    projectId: 'zaroorat-18d28',
    authDomain: 'zaroorat-18d28.firebaseapp.com',
    storageBucket: 'zaroorat-18d28.firebasestorage.app',
    measurementId: 'G-6EJ8FS3FZP',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAEcJyvBOfHJd4rXhAvQk-NHn8YU_YqBxk',
    appId: '1:1097635867214:android:73506c7555a07eec8eb11f',
    messagingSenderId: '1097635867214',
    projectId: 'zaroorat-18d28',
    storageBucket: 'zaroorat-18d28.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAEcJyvBOfHJd4rXhAvQk-NHn8YU_YqBxk',
    appId: '1:1097635867214:ios:02a422cf684cf8448eb11f',
    messagingSenderId: '1097635867214',
    projectId: 'zaroorat-18d28',
    storageBucket: 'zaroorat-18d28.firebasestorage.app',
    iosBundleId: 'com.example.zarooratApp',
  );
}
