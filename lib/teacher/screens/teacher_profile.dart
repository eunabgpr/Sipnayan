import 'package:flutter/material.dart';

class TeacherProfile extends StatelessWidget {
  final String teacherName;
  final String token;

  const TeacherProfile({
    super.key,
    required this.teacherName,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: Center(
        child: Text(
          teacherName,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
