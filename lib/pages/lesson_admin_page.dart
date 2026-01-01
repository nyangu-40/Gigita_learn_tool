// lib/pages/lesson_content_page.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/lesson.dart';

class LessonContentPage extends StatelessWidget {
  final Lesson lesson;

  const LessonContentPage({Key? key, required this.lesson}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(lesson.title),
        backgroundColor: Colors.blueGrey,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Lesson Content ---
            Text(
              lesson.content,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 30),

            // A simple "Mark Complete" button
            Center(
              child: ElevatedButton.icon(
                onPressed: () async {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text("Please log in to track progress.")));
                    return;
                  }

                  try {
                    // Write the completion record to the user's progress subcollection
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('progress')
                        .doc(lesson
                            .id) // Use the lesson ID as the progress document ID
                        .set({
                      'completedAt': Timestamp.now(),
                      'lessonTitle': lesson.title,
                    });

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                                Text('${lesson.title} marked as complete!')),
                      );
                      // Pop the page to refresh the CourseDetailPage progress
                      Navigator.pop(context);
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Failed to mark complete: $e")));
                  }
                },
                icon: const Icon(Icons.check_circle),
                label: const Text("Mark as Complete"),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
