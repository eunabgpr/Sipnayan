import 'package:flutter/material.dart';
import 'subject_detail.dart';

class AlgebraScreen extends StatelessWidget {
  const AlgebraScreen({super.key});

  static const topics = [
    'Variables & Expressions',
    'Linear Equations',
    'Inequalities',
    'Quadratics',
    'Functions',
  ];

  static const gradientColors = [
    Color(0xFFC084FC),
    Color(0xFFA855F7),
  ];

  @override
  Widget build(BuildContext context) {
    return const SubjectDetailScreen(
      subject: 'Algebra',
      topics: topics,
      gradientColors: gradientColors,
    );
  }
}
