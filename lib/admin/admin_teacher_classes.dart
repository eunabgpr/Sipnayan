import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Colors.white;
const Color _primary = Color(0xFF245E68);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);
const Color _red = Color(0xFFB42335);

/// Admin screen: search for a teacher, view classes currently assigned to
/// them, and assign/remove classes (up to [_maxClasses] at a time). Backed
/// by GET/PUT /api/admin/teachers/:teacherId/classes.
class AdminTeacherClassesScreen extends StatefulWidget {
  const AdminTeacherClassesScreen({
    super.key,
    required this.token,
    this.initialTeacherId,
  });

  final String token;
  final int? initialTeacherId;

  @override
  State<AdminTeacherClassesScreen> createState() =>
      _AdminTeacherClassesScreenState();
}

class _AdminTeacherClassesScreenState extends State<AdminTeacherClassesScreen> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  bool _isLoadingTeachers = true;
  bool _isLoadingAssignment = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _classes = [];
  String _teacherSearch = '';

  int? _selectedTeacherId;
  Set<int> _selectedClassIds = {};
  int _maxClasses = 2;

  @override
  void initState() {
    super.initState();
    _selectedTeacherId = widget.initialTeacherId;
    _loadTeachersAndClasses();
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

  Future<void> _loadTeachersAndClasses() async {
    setState(() {
      _isLoadingTeachers = true;
      _errorMessage = null;
    });

    try {
      final usersResponse = await http.get(
        Uri.parse('$baseUrl/api/admin/users'),
        headers: _headers,
      );
      final classesResponse = await http.get(
        Uri.parse('$baseUrl/api/admin/classes'),
        headers: _headers,
      );

      final usersData = jsonDecode(usersResponse.body);
      final classesData = jsonDecode(classesResponse.body);

      if (usersResponse.statusCode != 200 ||
          classesResponse.statusCode != 200) {
        throw Exception('Failed to load teachers and classes.');
      }

      final teachers = (usersData is List ? usersData : [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((user) => user['role'] == 'Teacher')
          .toList();

      final classes = (classesData is List ? classesData : [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _teachers = teachers;
        _classes = classes;
      });

      if (_selectedTeacherId != null) {
        await _loadTeacherAssignment(_selectedTeacherId!);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTeachers = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filteredTeachers {
    final query = _teacherSearch.trim().toLowerCase();
    if (query.isEmpty) return _teachers;

    return _teachers.where((teacher) {
      final name = teacher['full_name']?.toString().toLowerCase() ?? '';
      final number = teacher['student_number']?.toString().toLowerCase() ?? '';
      return name.contains(query) || number.contains(query);
    }).toList();
  }

  Future<void> _selectTeacher(int teacherId) async {
    setState(() {
      _selectedTeacherId = teacherId;
      _selectedClassIds = {};
    });
    await _loadTeacherAssignment(teacherId);
  }

  Future<void> _loadTeacherAssignment(int teacherId) async {
    setState(() {
      _isLoadingAssignment = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/teachers/$teacherId/classes'),
        headers: _headers,
      );
      final data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          data is Map
              ? (data['message'] ?? 'Failed to load assignments.')
              : 'Failed to load assignments.',
        );
      }

      final assignedClasses = (data['classes'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => _toInt(item['class_id']))
          .whereType<int>()
          .toSet();

      if (!mounted) return;
      setState(() {
        _selectedClassIds = assignedClasses;
        _maxClasses = _toInt(data['max_classes']) ?? 2;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAssignment = false;
        });
      }
    }
  }

  void _toggleClass(int classId) {
    setState(() {
      if (_selectedClassIds.contains(classId)) {
        _selectedClassIds.remove(classId);
        return;
      }

      if (_selectedClassIds.length >= _maxClasses) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'A teacher can be assigned to at most $_maxClasses classes.',
            ),
          ),
        );
        return;
      }

      _selectedClassIds.add(classId);
    });
  }

  String _classLabel(Map<String, dynamic> classItem) {
    final grade = classItem['grade_level']?.toString() ?? 'Class';
    final section = classItem['section']?.toString() ?? '';
    final year = classItem['school_year']?.toString() ?? '';
    return '$grade${section.isEmpty ? '' : ' - $section'}${year.isEmpty ? '' : ' ($year)'}';
  }

  String? _classTeacherLabel(Map<String, dynamic> classItem) {
    final teachers = (classItem['teachers'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => item['teacher_name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    if (teachers.isEmpty) return null;
    return teachers.join(', ');
  }

  Future<void> _save() async {
    final teacherId = _selectedTeacherId;
    if (teacherId == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/admin/teachers/$teacherId/classes'),
        headers: _headers,
        body: jsonEncode({
          'class_ids': _selectedClassIds.toList(),
        }),
      );
      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message']?.toString() ?? 'Class assignments updated.',
            ),
            backgroundColor: _primary,
          ),
        );
        await _loadTeachersAndClasses();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data is Map
                  ? (data['message']?.toString() ??
                      'Failed to save assignments.')
                  : 'Failed to save assignments.',
            ),
            backgroundColor: _red,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to connect to the server.'),
          backgroundColor: _red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: _background,
        title: const Text('Manage Teacher Classes'),
      ),
      body: SafeArea(
        child: _isLoadingTeachers
            ? const Center(child: CircularProgressIndicator(color: _primary))
            : LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 900;

                  final teacherPanel = _buildTeacherPanel();
                  final assignmentPanel = _buildAssignmentPanel();

                  if (isWide) {
                    return Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 340, child: teacherPanel),
                          const SizedBox(width: 18),
                          Expanded(child: assignmentPanel),
                        ],
                      ),
                    );
                  }

                  return ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      teacherPanel,
                      const SizedBox(height: 18),
                      assignmentPanel,
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _buildTeacherPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Teachers',
            style: TextStyle(
              color: _text,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            onChanged: (value) => setState(() => _teacherSearch = value),
            decoration: InputDecoration(
              hintText: 'Search by name or employee number',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: _background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: _red),
              ),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: _filteredTeachers.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No teachers found.',
                      style: TextStyle(color: _muted),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: _filteredTeachers.length,
                    itemBuilder: (context, index) {
                      final teacher = _filteredTeachers[index];
                      final teacherId = _toInt(teacher['user_id']);
                      final isSelected = teacherId == _selectedTeacherId;

                      return ListTile(
                        selected: isSelected,
                        selectedTileColor: _primary.withOpacity(0.08),
                        title: Text(
                          teacher['full_name']?.toString() ?? 'Teacher',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          teacher['student_number']?.toString() ?? '',
                        ),
                        onTap: teacherId == null
                            ? null
                            : () => _selectTeacher(teacherId),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentPanel() {
    final teacherId = _selectedTeacherId;

    if (teacherId == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
        ),
        child: const Center(
          child: Text(
            'Select a teacher to view and manage class assignments.',
            style: TextStyle(color: _muted),
          ),
        ),
      );
    }

    final teacher = _teachers.firstWhere(
      (item) => _toInt(item['user_id']) == teacherId,
      orElse: () => <String, dynamic>{},
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            teacher['full_name']?.toString() ?? 'Teacher',
            style: const TextStyle(
              color: _text,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Assign up to $_maxClasses classes. Currently selected: '
            '${_selectedClassIds.length}/$_maxClasses',
            style: const TextStyle(color: _muted),
          ),
          const SizedBox(height: 14),
          if (_isLoadingAssignment)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator(color: _primary)),
            )
          else
            ..._classes.map((classItem) {
              final classId = _toInt(classItem['class_id']);
              final isChecked =
                  classId != null && _selectedClassIds.contains(classId);
              final currentTeacher = _classTeacherLabel(classItem);

              return CheckboxListTile(
                value: isChecked,
                onChanged:
                    classId == null ? null : (_) => _toggleClass(classId),
                title: Text(_classLabel(classItem)),
                subtitle: currentTeacher == null
                    ? null
                    : Text(
                        'Currently assigned to: $currentTeacher',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                activeColor: _primary,
                controlAffinity: ListTileControlAffinity.leading,
              );
            }),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(backgroundColor: _primary),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Assignments'),
            ),
          ),
        ],
      ),
    );
  }
}
