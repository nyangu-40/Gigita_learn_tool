import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'course_admin_page.dart';
import '../../auth/login_page.dart';

class AdminPage extends StatefulWidget {
  final String userName;
  const AdminPage({Key? key, required this.userName}) : super(key: key);

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- Analytics Streams ---

  // Fetches real-time count of the users collection
  Stream<int> _fetchTotalUsers() {
    return _firestore.collection('users').snapshots().map((s) => s.docs.length);
  }

  // Fetches total quizzes across ALL courses using collectionGroup
  Stream<int> _fetchTotalQuizzes() {
    return _firestore
        .collectionGroup('lessons')
        .where('contentType', isEqualTo: 'quiz')
        .snapshots()
        .map((s) => s.docs.length);
  }

  Stream<List<Map<String, dynamic>>> _fetchPopularCourses() {
    return _firestore.collection('courses').snapshots().map((snapshot) {
      List<Map<String, dynamic>> courses = snapshot.docs.map((doc) {
        final data = doc.data();
        int count =
            data.containsKey('enrollmentCount') ? data['enrollmentCount'] : 0;
        return {
          'id': doc.id,
          'name': data['title'] ?? 'Untitled Course',
          'count': count,
        };
      }).toList();
      courses.sort((a, b) => b['count'].compareTo(a['count']));
      return courses.take(3).toList();
    });
  }

  // --- UI Components ---

  Widget _buildStatCard(String title, Stream<dynamic> stream, Color color) {
    return Expanded(
      child: Card(
        color: color.withOpacity(0.1),
        elevation: 0,
        shape: RoundedRectangleBorder(
            side: BorderSide(color: color.withOpacity(0.2)),
            borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
          child: Column(
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54),
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              StreamBuilder<dynamic>(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2));
                  }
                  return Text(snapshot.data?.toString() ?? '0',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: color));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: Colors.red[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
              icon: const Icon(Icons.logout), onPressed: () => _logout(context))
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Welcome, ${widget.userName}',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 25),

            const Text("Platform Metrics",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            const SizedBox(height: 10),

            // STATS ROW
            Row(
              children: [
                _buildStatCard("Total Users", _fetchTotalUsers(), Colors.blue),
                _buildStatCard(
                    "Total Courses",
                    _firestore
                        .collection('courses')
                        .snapshots()
                        .map((s) => s.docs.length),
                    Colors.orange),
                _buildStatCard(
                    "Total Quizzes", _fetchTotalQuizzes(), Colors.green),
              ],
            ),

            const SizedBox(height: 30),
            const Text("Most Enrolled Courses",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),

            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _fetchPopularCourses(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Text("No enrollment data yet.",
                        textAlign: TextAlign.center),
                  );
                }
                final courses = snapshot.data!;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: courses.length,
                  itemBuilder: (context, index) => ListTile(
                    leading: CircleAvatar(
                        backgroundColor: Colors.red[50],
                        child: Text('${index + 1}',
                            style: TextStyle(color: Colors.red[700]))),
                    title: Text(courses[index]['name']),
                    trailing: Chip(
                      label: Text('${courses[index]['count']} Enrolls'),
                      backgroundColor: Colors.grey[200],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit_note),
              label: const Text("MANAGE COURSES & QUIZZES",
                  style: TextStyle(fontSize: 16)),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CourseAdminPage())),
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(18),
                  backgroundColor: Colors.red[700],
                  foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
