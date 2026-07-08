import 'package:flutter/material.dart';
import 'subject_detail.dart';

class GeometryScreen extends StatelessWidget {
  const GeometryScreen({super.key});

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
    return const SubjectDetailScreen(
      subject: 'Geometry',
      topics: topics,
      gradientColors: gradientColors,
    );
  }
}
