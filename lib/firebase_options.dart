import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return ios;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC7v6DNAYfiayZrVvjf913sWkNDXgdyQgQ',
    appId: '1:243515362364:web:94c81a6d75f1ef8aa44739',
    messagingSenderId: '243515362364',
    projectId: 'terron-platform-2026',
    authDomain: 'terron-platform-2026.firebaseapp.com',
    storageBucket: 'terron-platform-2026.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDzH-AnMn7_zmZFthZt-QfMneZGQjGW8UU',
    appId: '1:243515362364:android:77b67d8cf4795179a44739',
    messagingSenderId: '243515362364',
    projectId: 'terron-platform-2026',
    storageBucket: 'terron-platform-2026.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDMW12t5UlzNUa0_bHJ_119SdGYYfc4OwI',
    appId: '1:243515362364:ios:75953457957eed13a44739',
    messagingSenderId: '243515362364',
    projectId: 'terron-platform-2026',
    storageBucket: 'terron-platform-2026.firebasestorage.app',
    iosBundleId: 'com.terron.app',
  );
}
