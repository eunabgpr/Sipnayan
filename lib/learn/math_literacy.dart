import 'package:flutter/material.dart';
import 'subject_detail.dart';

class MathLiteracyScreen extends StatelessWidget {
  const MathLiteracyScreen({super.key});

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
    return const SubjectDetailScreen(
      subject: 'Math Literacy',
      topics: topics,
      gradientColors: gradientColors,
    );
  }
}
