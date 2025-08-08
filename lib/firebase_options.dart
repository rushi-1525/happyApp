// lib/firebase_options.dart

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError('DefaultFirebaseOptions have not been configured for iOS.');
      case TargetPlatform.macOS:
        throw UnsupportedError('DefaultFirebaseOptions have not been configured for macOS.');
      case TargetPlatform.windows:
        throw UnsupportedError('DefaultFirebaseOptions have not been configured for Windows.');
      case TargetPlatform.linux:
        throw UnsupportedError('DefaultFirebaseOptions have not been configured for Linux.');
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not supported for this platform.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyDvWJCym7JeFUvpZpvDDax1CxzqNCWwBLQ",
    authDomain: "happeymood-a06f1.firebaseapp.com",
    projectId: "happeymood-a06f1",
    storageBucket: "happeymood-a06f1.firebasestorage.app",
    messagingSenderId: "304725982276",
    appId: "1:304725982276:web:06b5f68be591f5f467d011",
    measurementId: "G-K3P65ZD3YS"
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyAeID96l9IkBXvvHgb1FnfC1ZpX1wXqpxU",
    appId: "1:304725982276:android:1aeb6c9176a10c0767d011",
    messagingSenderId: "304725982276",
    projectId: "happeymood-a06f1",
    storageBucket: "happeymood-a06f1.firebasestorage.app",
  );
}