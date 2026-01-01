// lib/models/lesson.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Lesson {
  final String id;
  final String title;
  final String content;
  final int order;
  final String contentType;

  Lesson({
    required this.id,
    required this.title,
    required this.content,
    required this.order,
    required this.contentType,
  });

  factory Lesson.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;

    if (data == null) {
      throw Exception("Lesson document data is null.");
    }

    return Lesson(
      id: doc.id,
      title: data['title'] ?? 'Untitled Lesson',
      content: data['content'] ?? '',
      order: (data['order'] as num?)?.toInt() ?? 0,
      contentType: data['contentType'] ?? 'text',
    );
  }
}
