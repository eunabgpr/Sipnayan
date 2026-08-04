import 'package:flutter/material.dart';

import 'subject_detail.dart';

class GeometryScreen extends StatelessWidget {
  const GeometryScreen({
    super.key,
    required this.studentId,
    required this.token,
  });

  final int studentId;
  final String token;

  static const topics = [
    'Properties of Trapezoids and Kites',
    'Triangle Congruence, CPCTC, and Two-Column Proofs',
  ];

  static const gradientColors = [
    Color(0xFF667EEA),
    Color(0xFF764BA2),
  ];

  @override
  Widget build(BuildContext context) {
    return SubjectDetailScreen(
      studentId: studentId,
      token: token,
      subject: 'Geometry',
      topics: topics,
      gradientColors: gradientColors,
    );
  }
}
