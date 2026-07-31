import 'package:flutter/material.dart';

import 'subject_detail.dart';

class ArithmeticScreen extends StatelessWidget {
  const ArithmeticScreen({
    super.key,
    required this.studentId,
    required this.token,
  });

  final int studentId;
  final String token;

  static const topics = [
    'Basic Operations',
    'Fractions',
    'Decimals',
    'Ratios',
    'Percentages',
  ];

  static const gradientColors = [
    Color(0xFFFF8C42),
    Color(0xFFE85D04),
  ];

  @override
  Widget build(BuildContext context) {
    return SubjectDetailScreen(
      studentId: studentId,
      token: token,
      subject: 'Arithmetic',
      topics: topics,
      gradientColors: gradientColors,
    );
  }
}
