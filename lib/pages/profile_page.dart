// lib/pages/profile_page.dart (FINAL VERSION with Secure Logout)

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/login_page.dart'; // 🚨 NEW: Import the LoginPage widget

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // 🚨 NOTE: It's safer to read the user inside build() or listeners for real-time changes
  // final User? _user = FirebaseAuth.instance.currentUser;
  // We will re-read the user in the build method.

  // --- Firestore Data Fetching Functions ---

  // Fetches the total number of lessons completed across all courses
  Stream<int> _fetchTotalLessonsCompleted(User user) {
    // We use a snapshot listener on the enrollments collection
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('enrollments')
        .snapshots()
        .asyncMap((enrollmentsSnapshot) async {
      int totalLessons = 0;

      // For each enrollment, query the progress subcollection
      for (var enrollmentDoc in enrollmentsSnapshot.docs) {
        final progressSnapshot = await enrollmentDoc.reference
            .collection('progress')
            .where('completed', isEqualTo: true)
            .get();
        totalLessons += progressSnapshot.docs.length;
      }
      return totalLessons;
    });
  }

  // Fetches the number of courses where all lessons have been completed
  Stream<int> _fetchTotalCoursesCompleted(User user) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('enrollments')
        .snapshots()
        .asyncMap((enrollmentsSnapshot) async {
      int completedCourses = 0;

      for (var enrollmentDoc in enrollmentsSnapshot.docs) {
        final courseId = enrollmentDoc.id;

        // 1. Get the main course document to find totalLessons
        final courseDoc = await FirebaseFirestore.instance
            .collection('courses')
            .doc(courseId)
            .get();

        final totalLessons = courseDoc.data()?['totalLessons'] ?? 0;

        // If course has no lessons, skip it
        if (totalLessons == 0) continue;

        // 2. Count the user's completed lessons for this course
        final completedSnapshot = await enrollmentDoc.reference
            .collection('progress')
            .where('completed', isEqualTo: true)
            .get();

        final completedCount = completedSnapshot.docs.length;

        // 3. Check for 100% completion
        if (completedCount >= totalLessons) {
          completedCourses++;
        }
      }
      return completedCourses;
    });
  }

  // --- UI Builder Functions ---

  // Builds a single statistic card
  Widget _buildStatCard(String title, Stream<int> stream) {
    return Expanded(
      child: Card(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Text(title,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              StreamBuilder<int>(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2));
                  }
                  return Text(
                    snapshot.data?.toString() ?? '0',
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Read the current user dynamically
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // 🚨 FIX: This is the code that displays the message in your image.
      // This part is correct, but it relies on the parent MainLayout still existing.
      return Scaffold(
        appBar: AppBar(title: const Text("Profile")),
        body: const Center(child: Text("Please log in to view your profile.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Profile"),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              // 🚨 CRITICAL FIX: Force the navigation to LoginPage
              // and clear the stack to prevent the previous UI from showing up.
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                  (Route<dynamic> route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- User Info Card ---
            Card(
              elevation: 3,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.secondary,
                  child: Text(user.email![0].toUpperCase(),
                      style: const TextStyle(color: Colors.white)),
                ),
                title: Text(
                  user.displayName ?? 'User Name',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(user.email!),
                trailing: IconButton(
                  icon: const Icon(Icons.edit, color: Colors.indigo),
                  onPressed: () {
                    // TODO: Implement dialog or page for editing display name
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content:
                            Text('Edit profile functionality coming soon!')));
                  },
                ),
              ),
            ),

            const SizedBox(height: 30),

            // --- Learning Statistics Header ---
            const Text(
              "Learning Statistics",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Divider(),

            // --- Statistic Cards (Uses the new Streams) ---
            Row(
              children: [
                _buildStatCard(
                    "Courses Completed", _fetchTotalCoursesCompleted(user)),
                _buildStatCard(
                    "Lessons Completed", _fetchTotalLessonsCompleted(user)),
              ],
            ),

            const SizedBox(height: 30),

            // --- Certificates/Achievements (Placeholder) ---
            const Text(
              "Achievements & Certificates",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Center(
                child: Text(
                  "Complete a course to unlock your first certificate!",
                  style: TextStyle(
                      fontStyle: FontStyle.italic, color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
