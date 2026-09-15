import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/aoi_config.dart';
import '../screens/teacher_assessments.dart';
import '../screens/teacher_content.dart';
import '../screens/teacher_profile.dart';
import '../screens/teacher_quizzes.dart';
import '../teacher_dashboard.dart';

class TeacherNavigation extends StatefulWidget {
  const TeacherNavigation({
    super.key,
    required this.teacherName,
    required this.token,
    this.classId,
  });

  final String teacherName;
  final String token;
  final int? classId;

  @override
  State<TeacherNavigation> createState() => _TeacherNavigationState();
}

class _TeacherNavigationState extends State<TeacherNavigation> {
  int _selectedIndex = 0;

  List<Map<String, dynamic>> _classes = [];
  int? _selectedClassId;

  @override
  void initState() {
    super.initState();

    _selectedClassId = widget.classId;
    _loadClasses();
  }

  List<Widget> _buildPages() {
    final classId = _selectedClassId;

    return [
      TeacherDashboard(
        teacherName: widget.teacherName,
        className: classId == null
            ? 'Loading assigned class'
            : 'Assigned Class: $classId',
        token: widget.token,
        classId: classId,
      ),
      TeacherContent(
        token: widget.token,
        classId: classId,
      ),
      TeacherAssessments(
        token: widget.token,
        classId: classId,
      ),
      TeacherQuizzes(
        token: widget.token,
        classId: classId,
      ),
      TeacherProfile(
        teacherName: widget.teacherName,
        token: widget.token,
        classId: classId,
      ),
    ];
  }

  Future<void> _loadClasses() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/teacher/classes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode != 200) return;

      final decoded = jsonDecode(response.body);
      final rawClasses = decoded is Map ? decoded['classes'] : null;

      if (!mounted || rawClasses is! List) return;

      setState(() {
        _classes = rawClasses
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        if (_selectedClassId == null && _classes.isNotEmpty) {
          _selectedClassId = int.tryParse(
            _classes.first['class_id']?.toString() ?? '',
          );
        }
      });
    } catch (_) {
      // The originally assigned class remains available if loading fails.
    }
  }

  String _classLabel(Map<String, dynamic> item) {
    final grade = item['grade_level']?.toString() ?? 'Class';
    final section = item['section']?.toString() ?? '';
    return '$grade${section.isEmpty ? '' : ' - $section'}';
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          if (_classes.length > 1)
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: DropdownButtonFormField<int>(
                  initialValue: _selectedClassId,
                  decoration: const InputDecoration(
                    labelText: 'Class',
                    prefixIcon: Icon(Icons.class_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _classes.map((item) {
                    final id = int.tryParse(
                      item['class_id']?.toString() ?? '',
                    );
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(_classLabel(item)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null || value == _selectedClassId) return;
                    setState(() {
                      _selectedClassId = value;
                    });
                  },
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: _buildPages(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF245E68),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book),
            label: 'Content',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_outlined),
            activeIcon: Icon(Icons.analytics),
            label: 'Assess',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Quizzes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
