import 'package:flutter/material.dart';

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

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();

    _pages = [
      TeacherDashboard(
        teacherName: widget.teacherName,
        className: widget.classId == null
            ? 'Loading assigned class'
            : 'Assigned Class: ${widget.classId}',
        token: widget.token,
        classId: widget.classId,
      ),
      TeacherContent(
        token: widget.token,
        classId: widget.classId,
      ),
      TeacherAssessments(
        token: widget.token,
        classId: widget.classId,
      ),
      TeacherQuizzes(
        token: widget.token,
        classId: widget.classId,
      ),
      TeacherProfile(
        teacherName: widget.teacherName,
        token: widget.token,
        classId: widget.classId,
      ),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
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
