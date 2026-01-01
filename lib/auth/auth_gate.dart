// lib/auth/auth_gate.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../pages/main_layout.dart';
import '../pages/admin/admin_page.dart';
import '../auth/login_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginPage();
        }

        final User user = snapshot.data!;

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }

            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              final data = userSnapshot.data!.data() as Map<String, dynamic>?;

              final role =
                  (data?['role']?.toString() ?? 'user').trim().toLowerCase();

              final userName = data?['name'] ?? user.displayName ?? user.email;

              if (role == 'admin') {
                return AdminPage(userName: userName ?? 'Admin User');
              } else {
                return const MainLayout();
              }
            }

            // Failure Case: Profile Missing - signs out user
            Future.microtask(() async {
              await FirebaseAuth.instance.signOut();
            });

            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Profile data unavailable. Signing out..."),
                    const CircularProgressIndicator(),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
