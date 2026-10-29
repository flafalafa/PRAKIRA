// File generated for PRAKIRA Firebase configuration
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
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCKLPxDD987XWdwEjAXFuYx_5r5KqhQvcg',
    appId: '1:219115849710:android:c4edd16c18f7913f8bf0ff',
    messagingSenderId: '219115849710',
    projectId: 'prakira-ae04c',
    storageBucket: 'prakira-ae04c.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAjSZ8spA-DwzOIEF-SrqKWgGE7KC4C7pQ',
    appId: '1:219115849710:ios:a89707834717342e8bf0ff',
    messagingSenderId: '219115849710',
    projectId: 'prakira-ae04c',
    storageBucket: 'prakira-ae04c.firebasestorage.app',
    iosBundleId: 'com.prakira.app',
  );
}
