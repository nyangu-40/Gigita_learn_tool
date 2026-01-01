// lib/main.dart (FINAL CODE WITH AUTH GUARD)

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 🚨 NEW: Import Auth package
import 'firebase_options.dart';

import 'pages/main_layout.dart';
// 🚨 NEW: You need to create this login page file
import 'auth/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nyangu Academy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple, primary: Colors.deepPurple),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          ),
        ),
        useMaterial3: true,
      ),

      // 🚨 CRITICAL CHANGE: AUTHENTICATION GUARD
      home: StreamBuilder<User?>(
        // Listen to the authentication state stream
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // 1. Connection State: Show a loading indicator
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Authentication State: Check if the user is logged in
          if (snapshot.hasData) {
            // User is logged in: Show the main application content (Home, Library, Profile)
            return const MainLayout();
          } else {
            // User is NOT logged in (null): Redirect to the login page
            return const LoginPage();
          }
        },
      ),
    );
  }
}
