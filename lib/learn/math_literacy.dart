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

  static const topics = [
    'Money & Finance',
    'Graphs & Charts',
    'Measurement',
    'Data Interpretation',
    'Time & Schedules',
  ];

  static const gradientColors = [
    Color(0xFF22C55E),
    Color(0xFF16A34A),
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
