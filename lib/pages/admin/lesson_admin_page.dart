import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/course.dart';

class LessonAdminPage extends StatefulWidget {
  final Course course;
  final String? lessonId;
  final Map<String, dynamic>? initialData;

  const LessonAdminPage(
      {super.key, required this.course, this.lessonId, this.initialData});

  @override
  State<LessonAdminPage> createState() => _LessonAdminPageState();
}

class _LessonAdminPageState extends State<LessonAdminPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;
  late TextEditingController _videoUrlCtrl;
  late TextEditingController _orderCtrl; // RESTORED
  String _contentType = 'text';

  List<Map<String, dynamic>> _questions = [];

  @override
  void initState() {
    super.initState();
    _titleCtrl =
        TextEditingController(text: widget.initialData?['title'] ?? '');
    _contentCtrl =
        TextEditingController(text: widget.initialData?['content'] ?? '');
    _videoUrlCtrl =
        TextEditingController(text: widget.initialData?['videoUrl'] ?? '');
    _orderCtrl = TextEditingController(
        text: widget.initialData?['order']?.toString() ?? '1'); // RESTORED
    _contentType = widget.initialData?['contentType'] ?? 'text';

    if (widget.initialData?['questions'] != null) {
      _questions =
          List<Map<String, dynamic>>.from(widget.initialData!['questions']);
    } else if (_contentType == 'quiz') {
      _addQuestion();
    }
  }

  void _addQuestion() {
    setState(() {
      _questions.add({
        'questionText': '',
        'options': ['', '', '', ''],
        'correctAnswerIndex': 0,
      });
    });
  }

  void _removeQuestion(int index) {
    setState(() => _questions.removeAt(index));
  }

  Future<void> _saveLesson() async {
    if (!_formKey.currentState!.validate()) return;

    Map<String, dynamic> lessonData = {
      'title': _titleCtrl.text.trim(),
      'contentType': _contentType,
      'order': int.tryParse(_orderCtrl.text.trim()) ?? 1, // SAVING ORDER
      'updatedAt': Timestamp.now(),
    };

    if (_contentType == 'quiz') {
      lessonData['questions'] = _questions;
      lessonData['content'] = "";
      lessonData['videoUrl'] = "";
    } else {
      lessonData['content'] = _contentCtrl.text.trim();
      lessonData['videoUrl'] = _videoUrlCtrl.text.trim();
      lessonData['questions'] = [];
    }

    try {
      final docRef = FirebaseFirestore.instance
          .collection('courses')
          .doc(widget.course.id)
          .collection('lessons');
      if (widget.lessonId != null) {
        await docRef.doc(widget.lessonId).update(lessonData);
      } else {
        lessonData['createdAt'] = Timestamp.now();
        await docRef.add(lessonData);
        // Increment lesson count
        await FirebaseFirestore.instance
            .collection('courses')
            .doc(widget.course.id)
            .update({'totalLessons': FieldValue.increment(1)});
      }
      Navigator.pop(context);
    } catch (e) {
      debugPrint("Save error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lessonId == null ? "Add New Lesson" : "Edit Lesson"),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- ROW FOR TITLE AND ORDER ---
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: TextFormField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                          labelText: "Lesson Title",
                          border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _orderCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: "No.",
                          border: OutlineInputBorder(),
                          hintText: "1"),
                      validator: (v) => v!.isEmpty ? "!" : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              DropdownButtonFormField<String>(
                value: _contentType,
                items: const [
                  DropdownMenuItem(
                      value: 'text',
                      child: Text("Video + Notes (Cisco Style)")),
                  DropdownMenuItem(
                      value: 'quiz', child: Text("Quiz Assessment")),
                ],
                onChanged: (val) => setState(() {
                  _contentType = val!;
                  if (_contentType == 'quiz' && _questions.isEmpty)
                    _addQuestion();
                }),
                decoration: const InputDecoration(
                    labelText: "Lesson Type", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 25),

              // --- TEXT + VIDEO SECTION ---
              if (_contentType == 'text') ...[
                const Text("YouTube URL",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                TextFormField(
                  controller: _videoUrlCtrl,
                  decoration: const InputDecoration(
                      hintText: "https://youtube.com/watch?v=...",
                      prefixIcon: Icon(Icons.link)),
                ),
                const SizedBox(height: 20),
                const Text("Notes (Use [VIDEO] tag to position player)",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _contentCtrl,
                  maxLines: 15,
                  decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: "Type notes here..."),
                ),
              ],

              // --- QUIZ SECTION ---
              if (_contentType == 'quiz') ...[
                const Divider(height: 40, thickness: 2),
                const Text("QUESTIONS",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _questions.length,
                  itemBuilder: (context, qIdx) {
                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.only(bottom: 20),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            TextFormField(
                              initialValue: _questions[qIdx]['questionText'],
                              decoration: InputDecoration(
                                  labelText: "Question ${qIdx + 1}"),
                              onChanged: (v) =>
                                  _questions[qIdx]['questionText'] = v,
                            ),
                            const SizedBox(height: 10),
                            ...List.generate(
                                4,
                                (optIdx) => TextFormField(
                                      initialValue: _questions[qIdx]['options']
                                          [optIdx],
                                      decoration: InputDecoration(
                                          labelText: "Option ${optIdx + 1}"),
                                      onChanged: (v) => _questions[qIdx]
                                          ['options'][optIdx] = v,
                                    )),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<int>(
                              value: _questions[qIdx]['correctAnswerIndex'],
                              items: List.generate(
                                  4,
                                  (i) => DropdownMenuItem(
                                      value: i,
                                      child: Text(
                                          "Correct Answer: Option ${i + 1}"))),
                              onChanged: (v) => setState(() =>
                                  _questions[qIdx]['correctAnswerIndex'] = v!),
                              decoration: const InputDecoration(
                                  labelText: "Select the right answer"),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => _removeQuestion(qIdx),
                                icon:
                                    const Icon(Icons.delete, color: Colors.red),
                                label: const Text("Remove",
                                    style: TextStyle(color: Colors.red)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _addQuestion,
                    icon: const Icon(Icons.add),
                    label: const Text("ADD NEW QUESTION"),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        foregroundColor: Colors.black),
                  ),
                ),
              ],
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _saveLesson,
          style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15)),
          child: const Text("SAVE AND PUBLISH LESSON"),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _videoUrlCtrl.dispose();
    _orderCtrl.dispose();
    super.dispose();
  }
}
