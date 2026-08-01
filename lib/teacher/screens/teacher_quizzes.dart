import 'package:flutter/material.dart';

class TeacherQuizzes extends StatelessWidget {
  final String token;
  final int? classId;

  const TeacherQuizzes({
    super.key,
    required this.token,
    this.classId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quizzes'),
      ),
      body: Center(
        child: Text(
          classId == null ? 'No class assigned' : 'Assigned Class: $classId',
        ),
      ),
    );
  }
}
