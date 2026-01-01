import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/course.dart';
import 'lesson_content_page.dart';
import 'main_layout.dart';

class CourseDetailsPage extends StatefulWidget {
  final Course course;

  const CourseDetailsPage({Key? key, required this.course}) : super(key: key);

  @override
  State<CourseDetailsPage> createState() => _CourseDetailsPageState();
}

class _CourseDetailsPageState extends State<CourseDetailsPage> {
  // PDF GENERATION FUNCTION
  Future<void> _generateCertificate(String userName, String courseTitle) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        // 🚨 FIX: Removed parentheses from .landscape
        pageFormat: PdfPageFormat.a4.landscape,
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Container(
              padding: const pw.EdgeInsets.all(30),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 5, color: PdfColors.amber),
              ),
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text("NYANGU ACADEMY",
                      style: pw.TextStyle(
                          fontSize: 40, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 10),
                  pw.Divider(color: PdfColors.amber),
                  pw.SizedBox(height: 20),
                  pw.Text("CERTIFICATE OF COMPLETION",
                      style: pw.TextStyle(fontSize: 22, letterSpacing: 2)),
                  pw.SizedBox(height: 40),
                  pw.Text("This is to certify that",
                      style: pw.TextStyle(
                          fontSize: 16, fontStyle: pw.FontStyle.italic)),
                  pw.SizedBox(height: 10),
                  pw.Text(userName.toUpperCase(),
                      style: pw.TextStyle(
                          fontSize: 32, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 10),
                  pw.Text(
                      "has successfully completed the professional course:"),
                  pw.SizedBox(height: 5),
                  pw.Text(courseTitle,
                      style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.indigo)),
                  pw.SizedBox(height: 40),
                  pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                            "Date: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}"),
                        pw.Text(
                            "Verification ID: NYA-${widget.course.id.substring(0, 5)}"),
                      ])
                ],
              ),
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  // --- Enrollment Logic ---
  Future<void> _enrollUser(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      final enrollmentRef = firestore
          .collection('users')
          .doc(user.uid)
          .collection('enrollments')
          .doc(widget.course.id);

      final courseRef = firestore.collection('courses').doc(widget.course.id);

      batch.set(
          enrollmentRef,
          {
            'enrolledAt': FieldValue.serverTimestamp(),
            'courseTitle': widget.course.title,
          },
          SetOptions(merge: true));

      batch.set(
          courseRef,
          {
            'enrollmentCount': FieldValue.increment(1),
          },
          SetOptions(merge: true));

      await batch.commit();

      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (context) => const MainLayout(initialIndex: 1)),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint("Enrollment error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course.title),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // SECTION 1: Completion & Certificate Logic
          if (user != null)
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('enrollments')
                  .doc(widget.course.id)
                  .collection('progress')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();

                int completedCount = snapshot.data!.docs.length;
                double progressPercent = widget.course.totalLessons > 0
                    ? completedCount / widget.course.totalLessons
                    : 0;
                bool isFinished =
                    completedCount >= widget.course.totalLessons &&
                        widget.course.totalLessons > 0;

                return Container(
                  width: double.infinity,
                  color:
                      isFinished ? Colors.amber.shade50 : Colors.indigo.shade50,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Your Progress",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo.shade900)),
                          Text(
                              "$completedCount / ${widget.course.totalLessons} Lessons"),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progressPercent,
                        backgroundColor: Colors.grey.shade300,
                        color:
                            isFinished ? Colors.amber.shade700 : Colors.indigo,
                        minHeight: 10,
                      ),
                      if (isFinished) ...[
                        const SizedBox(height: 15),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.workspace_premium),
                          label: const Text("DOWNLOAD CERTIFICATE"),
                          onPressed: () => _generateCertificate(
                              user.displayName ?? "Valued Student",
                              widget.course.title),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber.shade800,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                        )
                      ]
                    ],
                  ),
                );
              },
            ),

          // SECTION 2: Enrollment Button & Lesson List
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user?.uid)
                  .collection('enrollments')
                  .doc(widget.course.id)
                  .snapshots(),
              builder: (context, enrollSnapshot) {
                final isEnrolled =
                    enrollSnapshot.hasData && enrollSnapshot.data!.exists;

                if (!isEnrolled) {
                  return Center(
                    child: ElevatedButton(
                      onPressed: () => _enrollUser(context),
                      child: const Text("Enroll to Unlock Lessons"),
                    ),
                  );
                }

                // Show Lessons if Enrolled
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('courses')
                      .doc(widget.course.id)
                      .collection('lessons')
                      .orderBy('order')
                      .snapshots(),
                  builder: (context, lessonSnapshot) {
                    if (!lessonSnapshot.hasData)
                      return const Center(child: CircularProgressIndicator());

                    return ListView.builder(
                      itemCount: lessonSnapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        var lessonDoc = lessonSnapshot.data!.docs[index];
                        var lessonData =
                            lessonDoc.data() as Map<String, dynamic>;

                        return ListTile(
                          leading: CircleAvatar(
                              child:
                                  Text("${lessonData['order'] ?? index + 1}")),
                          title: Text(lessonData['title'] ?? "Untitled Lesson"),
                          subtitle: Text("Type: ${lessonData['contentType']}"),
                          trailing: const Icon(Icons.play_circle_fill),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LessonContentPage(
                                  course: widget.course,
                                  lessonId: lessonDoc.id,
                                  lessonData: lessonData,
                                ),
                              )),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
