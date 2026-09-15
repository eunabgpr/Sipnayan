import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/aoi_config.dart';
import '../screens/teacher_assessments.dart';
import '../screens/teacher_content.dart';
import '../screens/teacher_profile.dart';
import '../screens/teacher_quizzes.dart';
import '../screens/teacher_students.dart';
import '../teacher_dashboard.dart';

const Color _navBackground = Color(0xFFFBFAF5);
const Color _navPrimary = Color(0xFF245E68);
const Color _navMuted = Color(0xFF6F6B68);
const Color _navBorder = Color(0xFFE6E0D5);

class TeacherNavigation extends StatefulWidget {
  const TeacherNavigation({
    super.key,
    required this.teacherName,
    required this.token,
    this.classId,
    this.initialClasses = const [],
  });

  final String teacherName;
  final String token;
  final int? classId;
  final List<Map<String, dynamic>> initialClasses;

  @override
  State<TeacherNavigation> createState() => _TeacherNavigationState();
}

class _TeacherNavigationState extends State<TeacherNavigation> {
  int _selectedIndex = 0;

  bool _isLoadingClasses = true;
  String? _classesError;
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
    _classes = widget.initialClasses;
    _selectedClassId = widget.classId ??
        (_classes.isNotEmpty ? _toInt(_classes.first['class_id']) : null);
    _isLoadingClasses = _classes.isEmpty;

    _loadClasses();
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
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

      final decoded = jsonDecode(response.body);

      if (response.statusCode != 200) {
        if (!mounted) return;
        setState(() {
          _classesError = decoded is Map
              ? decoded['message']?.toString() ?? 'Failed to load classes.'
              : 'Failed to load classes.';
        });
        return;
      }

      final rawClasses = decoded is Map ? decoded['classes'] : null;

      if (!mounted || rawClasses is! List) return;

      final classes = rawClasses
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      setState(() {
        _classes = classes;
        _classesError = null;

        final stillAssigned = classes.any(
          (item) => _toInt(item['class_id']) == _selectedClassId,
        );

        if (!stillAssigned) {
          _selectedClassId =
              classes.isNotEmpty ? _toInt(classes.first['class_id']) : null;
        }
      });
    } catch (_) {
      // Keep whatever classes were provided at login if the refresh fails.
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingClasses = false;
        });
      }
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

  List<Widget> _buildPages() {
    final classId = _selectedClassId;
    final match = classId == null
        ? <String, dynamic>{}
        : _classes.firstWhere(
            (item) => _toInt(item['class_id']) == classId,
            orElse: () => <String, dynamic>{},
          );
    final className = classId == null
        ? 'No class selected'
        : (match.isEmpty ? 'Assigned Class: $classId' : _classLabel(match));

    return [
      TeacherDashboard(
        teacherName: widget.teacherName,
        className: classId == null
            ? 'Loading assigned class'
            : 'Assigned Class: $classId',
        className: className,
        token: widget.token,
        classId: classId,
      ),
      TeacherStudents(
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
        Uri.parse('http://10.0.2.2:3000/api/teacher/classes'),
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
      // The dashboard remains usable with the class supplied at login.
    }
  }

  String _classLabel(Map<String, dynamic> item) {
    final grade = item['grade_level']?.toString() ?? 'Class';
    final section = item['section']?.toString() ?? '';
    return '$grade ${section.isEmpty ? '' : '- $section'}'.trim();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingClasses) {
      return const Scaffold(
        backgroundColor: _navBackground,
        body: Center(
          child: CircularProgressIndicator(color: _navPrimary),
        ),
      );
    }

    if (_classes.isEmpty) {
      return Scaffold(
        backgroundColor: _navBackground,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.school_outlined,
                    size: 56,
                    color: _navMuted,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _classesError ??
                        'No classes assigned. Please contact the administrator.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _navMuted,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _isLoadingClasses = true;
                      });
                      _loadClasses();
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _navBackground,
      body: Column(
        children: [
          if (_classes.length > 1)
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: DropdownButtonFormField<int>(
                  value: _selectedClassId,
                  decoration: const InputDecoration(
                    labelText: 'Class',
                    prefixIcon: Icon(Icons.class_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _classes.map((item) {
                    final id = int.tryParse(
                      item['class_id']?.toString() ?? '',
                    );
                  initialValue: _selectedClassId,
                  decoration: const InputDecoration(
                    labelText: 'Class',
                    prefixIcon: Icon(Icons.class_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _navBorder),
                    ),
                  ),
                  items: _classes.map((item) {
                    final id = _toInt(item['class_id']);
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
        selectedItemColor: _navPrimary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.groups_outlined),
            activeIcon: Icon(Icons.groups),
            label: 'Students',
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
