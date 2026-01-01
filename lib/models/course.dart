class Course {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final int totalLessons; // Critical for calculating 100% completion

  Course({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.totalLessons,
  });

  factory Course.fromFirestore(Map<String, dynamic> data, String id) {
    return Course(
      id: id,
      title: data['title'] ?? 'No Title',
      description: data['description'] ?? 'No Description',
      imageUrl: data['imageUrl'] ?? '',
      // Default to 1 to avoid division by zero errors in UI
      totalLessons: data['totalLessons'] ?? 1,
    );
  }
}
