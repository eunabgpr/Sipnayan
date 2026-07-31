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
    'Basic Shapes',
    'Angles',
    'Perimeter',
    'Area',
    'Volume',
    'Coordinate Geometry',
  ];

  static const gradientColors = [
    Color(0xFF818CF8),
    Color(0xFF6366F1),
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
