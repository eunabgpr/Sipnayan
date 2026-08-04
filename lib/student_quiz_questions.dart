import 'package:flutter/material.dart';

class StudentQuizQuestionsScreen extends StatelessWidget {
  const StudentQuizQuestionsScreen({
    super.key,
    required this.token,
    required this.quizId,
    required this.title,
  });

  final String token;
  final int quizId;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFAF5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFBFAF5),
        elevation: 0,
        title: Text(title),
      ),
      body: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFE8E1D6),
            ),
          ),
          child: Text(
            'Quiz ID: $quizId\n\nQuestions will load here next.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF202024),
              height: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
