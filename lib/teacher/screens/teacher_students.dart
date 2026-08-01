import 'package:flutter/material.dart';

class TeacherStudents extends StatelessWidget {
  final String token;
  final int? classId;

  const TeacherStudents({
    super.key,
    required this.token,
    this.classId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
      ),
      body: Center(
        child: Text(
          classId == null ? 'No class assigned' : 'Assigned Class: $classId',
        ),
      ),
    );
  }
}
