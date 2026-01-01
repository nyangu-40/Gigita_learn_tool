import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/course.dart';
import 'lesson_admin_page.dart';

class CourseAdminPage extends StatefulWidget {
  const CourseAdminPage({super.key});

  @override
  State<CourseAdminPage> createState() => _CourseAdminPageState();
}

class _CourseAdminPageState extends State<CourseAdminPage> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _editingCourseId;

  Future<void> _handleSaveCourse() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'title': _titleCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'updatedAt': Timestamp.now(),
    };

    try {
      if (_editingCourseId == null) {
        data['createdAt'] = Timestamp.now();
        data['totalLessons'] = 0;
        data['enrollmentCount'] = 0;
        await FirebaseFirestore.instance.collection('courses').add(data);
      } else {
        await FirebaseFirestore.instance
            .collection('courses')
            .doc(_editingCourseId)
            .update(data);
      }
      _clearForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_editingCourseId == null
                ? "Course added!"
                : "Course updated!")));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  void _clearForm() {
    setState(() {
      _editingCourseId = null;
      _titleCtrl.clear();
      _descCtrl.clear();
    });
  }

  void _startEditing(Course course) {
    setState(() {
      _editingCourseId = course.id;
      _titleCtrl.text = course.title;
      _descCtrl.text = course.description;
    });
  }

  // --- DELETE FUNCTION (RE-ADDED TO FIX COMPILE ERROR) ---
  Future<void> _deleteCourse(
      BuildContext context, String courseId, String courseTitle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content:
            Text('Delete "$courseTitle"? This removes ALL lessons inside it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final lessons = await FirebaseFirestore.instance
          .collection('courses')
          .doc(courseId)
          .collection('lessons')
          .get();
      for (var doc in lessons.docs) {
        await doc.reference.delete();
      }
      await FirebaseFirestore.instance
          .collection('courses')
          .doc(courseId)
          .delete();
    }
  }

  // --- MANAGE LESSONS (SHOWS LIST TO EDIT/REORDER) ---
  void _manageLessons(Course course) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        expand: false,
        builder: (_, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: Text("Lessons: ${course.title}",
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis)),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => LessonAdminPage(course: course))),
                    icon: const Icon(Icons.add),
                    label: const Text("New"),
                  )
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('courses')
                    .doc(course.id)
                    .collection('lessons')
                    .orderBy('order', descending: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());

                  return ListView.builder(
                    controller: controller,
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      var doc = snapshot.data!.docs[index];
                      var data = doc.data() as Map<String, dynamic>;

                      return ListTile(
                        leading: CircleAvatar(
                            child: Text("${data['order'] ?? index + 1}")),
                        title: Text(data['title'] ?? "Untitled"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon:
                                  const Icon(Icons.edit, color: Colors.orange),
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => LessonAdminPage(
                                            course: course,
                                            lessonId: doc.id,
                                            initialData: data,
                                          ))),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => doc.reference.delete(),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Courses"),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            color:
                _editingCourseId != null ? Colors.orange.shade50 : Colors.white,
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                      controller: _titleCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Course Title'),
                      validator: (v) => v!.isEmpty ? 'Required' : null),
                  TextFormField(
                      controller: _descCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Description'),
                      maxLines: 2),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (_editingCourseId != null)
                        TextButton(
                            onPressed: _clearForm, child: const Text("Cancel")),
                      ElevatedButton(
                          onPressed: _handleSaveCourse,
                          child: Text(_editingCourseId == null
                              ? "Add Course"
                              : "Save Changes")),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(thickness: 2),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());

                return ListView(
                  children: snapshot.data!.docs.map((doc) {
                    final course = Course.fromFirestore(
                        doc.data() as Map<String, dynamic>, doc.id);
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      child: ListTile(
                        title: Text(course.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.library_books,
                                  color: Colors.blue),
                              onPressed: () => _manageLessons(course),
                            ),
                            IconButton(
                              icon:
                                  const Icon(Icons.edit, color: Colors.orange),
                              onPressed: () => _startEditing(course),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteCourse(
                                  context, course.id, course.title),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
