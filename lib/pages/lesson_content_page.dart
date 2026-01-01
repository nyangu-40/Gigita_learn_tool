import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class LessonContentPage extends StatefulWidget {
  final dynamic course;
  final String lessonId;
  final Map<String, dynamic> lessonData;

  const LessonContentPage({
    Key? key,
    required this.course,
    required this.lessonId,
    required this.lessonData,
  }) : super(key: key);

  @override
  State<LessonContentPage> createState() => _LessonContentPageState();
}

class _LessonContentPageState extends State<LessonContentPage> {
  YoutubePlayerController? _ytController;
  final ScrollController _scrollController = ScrollController();

  bool _videoFinished = false;
  bool _hasReadToBottom = false;
  bool _isQuiz = false;
  Map<int, int> _selectedAnswers = {}; // Stores student answers

  @override
  void initState() {
    super.initState();

    final String videoUrl = widget.lessonData['videoUrl'] ?? '';
    final String contentType = widget.lessonData['contentType'] ?? 'text';
    _isQuiz = contentType == 'quiz';

    // 1. VIDEO INITIALIZATION
    if (videoUrl.isNotEmpty && !_isQuiz) {
      String? videoId = YoutubePlayer.convertUrlToId(videoUrl);
      if (videoId != null) {
        _ytController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(autoPlay: false),
        )..addListener(() {
            if (_ytController!.value.playerState == PlayerState.ended) {
              if (!_videoFinished) setState(() => _videoFinished = true);
            }
          });
      } else {
        _videoFinished = true; // Invalid URL shouldn't block progress
      }
    } else {
      _videoFinished = true; // No video = auto-pass video requirement
    }

    // 2. SCROLL INITIALIZATION
    if (!_isQuiz) {
      _scrollController.addListener(() {
        if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 50) {
          if (!_hasReadToBottom) setState(() => _hasReadToBottom = true);
        }
      });

      // Fix for "gh" / short lessons: check if content is smaller than screen
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients &&
            _scrollController.position.maxScrollExtent <= 0) {
          setState(() => _hasReadToBottom = true);
        }
      });
    } else {
      _hasReadToBottom = true; // Quizzes don't require scrolling
    }
  }

  // --- QUIZ UI ---
  Widget _buildQuiz() {
    List<dynamic> questions = widget.lessonData['questions'] ?? [];
    if (questions.isEmpty)
      return const Center(child: Text("No questions found."));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Quiz Assessment",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        ...List.generate(questions.length, (qIdx) {
          var q = questions[qIdx];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("${qIdx + 1}. ${q['questionText']}",
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  ...List.generate(4, (optIdx) {
                    return RadioListTile<int>(
                      title: Text(q['options'][optIdx]),
                      value: optIdx,
                      groupValue: _selectedAnswers[qIdx],
                      onChanged: (val) =>
                          setState(() => _selectedAnswers[qIdx] = val!),
                    );
                  }),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _submitQuiz,
          style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: Colors.indigo),
          child:
              const Text("SUBMIT QUIZ", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  void _submitQuiz() {
    List<dynamic> questions = widget.lessonData['questions'] ?? [];
    if (_selectedAnswers.length < questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please answer all questions.")));
      return;
    }
    int score = 0;
    for (int i = 0; i < questions.length; i++) {
      if (_selectedAnswers[i] == questions[i]['correctAnswerIndex']) score++;
    }
    _showResultDialog(score, questions.length);
  }

  void _showResultDialog(int score, int total) {
    bool passed = score == total; // Require 100% to pass
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(passed ? "Passed!" : "Try Again"),
        content: Text("Score: $score / $total"),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                if (passed) _markComplete();
              },
              child: const Text("OK"))
        ],
      ),
    );
  }

  Future<void> _markComplete() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('enrollments')
        .doc(widget.course.id)
        .collection('progress')
        .doc(widget.lessonId)
        .set({'completed': true}, SetOptions(merge: true));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    bool canFinish = _videoFinished && _hasReadToBottom;

    return Scaffold(
      appBar: AppBar(title: Text(widget.lessonData['title'] ?? 'Lesson')),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _isQuiz ? _buildQuiz() : _buildLessonContent(),
            const SizedBox(height: 40),
            if (!_isQuiz)
              ElevatedButton(
                onPressed: canFinish ? _markComplete : null,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 60),
                  backgroundColor: canFinish ? Colors.green : Colors.grey[300],
                ),
                child: Text(canFinish
                    ? "MARK AS FINISHED"
                    : "COMPLETE VIDEO & READ NOTES"),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonContent() {
    final String content = widget.lessonData['content'] ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_ytController != null) YoutubePlayer(controller: _ytController!),
        const SizedBox(height: 20),
        MarkdownBody(data: content.isEmpty ? "No content." : content),
      ],
    );
  }

  @override
  void dispose() {
    _ytController?.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
