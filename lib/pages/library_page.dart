// lib/pages/library_page.dart (FINAL VERSION with REAL PROGRESS CALCULATION)

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/course.dart';
import 'course_details_page.dart'; // Needed for navigation

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  // Function to build a single Enrolled Course item with real progress
  Widget _buildEnrolledCourseItem(
      BuildContext context, DocumentSnapshot enrollmentDoc) {
    final user = FirebaseAuth.instance.currentUser!;
    final enrollmentData = enrollmentDoc.data() as Map<String, dynamic>;
    final courseId = enrollmentDoc.id;
    final courseTitle = enrollmentData['courseTitle'] ?? 'Untitled Course';

    // 1. Stream the main Course document to get the totalLessons count
    final courseStream = FirebaseFirestore.instance
        .collection('courses')
        .doc(courseId)
        .snapshots();

    // 2. Stream the user's progress subcollection count
    final progressStream = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('enrollments')
        .doc(courseId)
        .collection('progress')
        .where('completed', isEqualTo: true) // Only count completed lessons
        .snapshots();

    return StreamBuilder<DocumentSnapshot>(
      stream: courseStream,
      builder: (context, courseSnapshot) {
        if (!courseSnapshot.hasData || !courseSnapshot.data!.exists) {
          // Fallback if course data is missing
          return const SizedBox.shrink();
        }

        final courseData = courseSnapshot.data!.data() as Map<String, dynamic>;
        // Use the updated Course model logic to get totalLessons
        final totalLessons = courseData['totalLessons'] ?? 1;

        return StreamBuilder<QuerySnapshot>(
          stream: progressStream,
          builder: (context, progressSnapshot) {
            if (progressSnapshot.connectionState == ConnectionState.waiting) {
              // Show a loading indicator in the list tile
              return _buildListTile(courseTitle, 0.0, true, null);
            }

            final completedLessons = progressSnapshot.data?.docs.length ?? 0;

            // 🚨 REAL PROGRESS CALCULATION: Avoid division by zero
            final progressPercentage =
                totalLessons > 0 ? completedLessons / totalLessons : 0.0;

            final progressText = totalLessons > 0
                ? '$completedLessons of $totalLessons lessons completed'
                : 'No lessons defined';

            // Build the final list tile with real data
            return _buildListTile(
              courseTitle,
              progressPercentage,
              false,
              progressText,
              // Pass the full Course object for navigation
              onTap: () {
                final course = Course.fromFirestore(courseData, courseId);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CourseDetailsPage(course: course),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // Helper function to build the ListTile UI (separates UI from logic)
  Widget _buildListTile(
      String title, double progress, bool isLoading, String? progressText,
      {VoidCallback? onTap}) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            isLoading
                ? const LinearProgressIndicator()
                : LinearProgressIndicator(
                    value: progress,
                    color: Colors.green.shade700,
                    backgroundColor: Colors.green.shade100,
                  ),
            const SizedBox(height: 4),
            Text(isLoading ? 'Loading progress...' : progressText!,
                style: const TextStyle(fontSize: 12)),
          ],
        ),
        trailing: isLoading ? null : const Icon(Icons.arrow_forward),
        onTap: isLoading ? null : onTap,
      ),
    );
  }

  // Main function to build the list of all enrolled courses
  Widget _buildEnrolledCoursesList(BuildContext context, User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('enrollments')
          .orderBy('enrolledAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                  "You are not currently enrolled in any courses. Find a course on the Home tab!"),
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final enrollmentDoc = snapshot.data!.docs[index];
            // Call the specialized function to handle the complex, nested streams for progress
            return _buildEnrolledCourseItem(context, enrollmentDoc);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("My Library")),
        body: const Center(
            child: Text("Please log in to view your enrolled courses.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Library"),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: _buildEnrolledCoursesList(context, user),
    );
  }
}
