// lib/widgets/learning_card.dart

import 'package:flutter/material.dart';
import '../models/course.dart';
import '../pages/course_details_page.dart'; // ✅ FIX 1: Corrected import path

class LearningCard extends StatelessWidget {
  final Course course;

  // ✅ FIX 4: Converted 'key' to a super parameter
  const LearningCard({
    required this.course,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    // You can define a fixed or theme-based color/icon here
    const cardColor = Colors.deepPurple;
    const cardIcon = Icons.menu_book;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            // ✅ FIX 2: Corrected class name
            builder: (context) => CourseDetailsPage(course: course),
          ),
        );
      },
      child: Card(
        color:
            cardColor, // ✅ FIX 3: Using a fixed color instead of course.color
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ✅ FIX 3: Using a fixed icon instead of course.icon
              Icon(
                cardIcon,
                color: Colors.white,
                size: 30,
              ),
              const SizedBox(height: 10),

              Text(
                course.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 5),

              Text(
                course.description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
