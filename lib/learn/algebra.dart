import 'package:flutter/material.dart';

import 'subject_detail.dart';

class AlgebraScreen extends StatelessWidget {
  const AlgebraScreen({
    super.key,
    required this.studentId,
    required this.token,
  });

  final int studentId;
  final String token;

  static const List<String> topics = [
    'Quadratic Functions — Modeling, Graphing, and Transformations',
    'Solving Quadratic Equations',
  ];

  static const List<Color> gradientColors = [
    Color(0xFFC084FC),
    Color(0xFFA855F7),
  ];

  @override
  Widget build(BuildContext context) {
    return SubjectDetailScreen(
      studentId: studentId,
      token: token,
      subject: 'Algebra',
      topics: topics,
      gradientColors: gradientColors,
    );
  }
}
