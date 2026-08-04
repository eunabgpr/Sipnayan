import 'package:flutter/material.dart';

import 'subject_detail.dart';

class MathLiteracyScreen extends StatelessWidget {
  const MathLiteracyScreen({
    super.key,
    required this.studentId,
    required this.token,
  });

  final int studentId;
  final String token;

  static const List<String> topics = [
    'Money & Finance',
    'Graphs & Charts',
    'Measurement',
    'Data Interpretation',
    'Time & Schedules',
  ];

  static const List<Color> gradientColors = [
    Color(0xFF38BDF8),
    Color(0xFF0284C7),
  ];

  @override
  Widget build(BuildContext context) {
    return SubjectDetailScreen(
      studentId: studentId,
      token: token,
      subject: 'Math Literacy',
      topics: topics,
      gradientColors: gradientColors,
    );
  }
}
