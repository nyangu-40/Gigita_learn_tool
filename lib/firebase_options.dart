// lib/firebase_options.dart

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

// A static class to hold your Firebase configuration options.
class DefaultFirebaseOptions {
  // 🚨 FIX: This is the required getter that the compiler was looking for.
  // It checks the platform and returns the correct configuration.
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    // Since we are primarily targeting Web in FlutLab,
    // we make Web the default fallback if platform detection is ambiguous.
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      default:
        return web; // Use the web configuration as the generic fallback
    }
  }

  // --- Configuration for Web Platform (Your provided data) ---
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyCq3h80yVELIxFqAmfLbyPwUYI1A_enrWA",
    authDomain: "nyangu-web.firebaseapp.com",
    projectId: "nyangu-web",
    storageBucket: "nyangu-web.firebasestorage.app",
    messagingSenderId: "468053298990",
    appId: "1:468053298990:web:dd78f888ba87e393a374bf",
    measurementId: "G-YBH2NJ7060",
  );

  // Optional: Define other platform options here if you want to expand later.
  // For now, they are unnecessary as 'currentPlatform' defaults to web.
}
