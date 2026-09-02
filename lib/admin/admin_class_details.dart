import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminClassDetails extends StatefulWidget {
  final String token;
  final int classId;

  const AdminClassDetails({
    super.key,
    required this.token,
    required this.classId,
  });

  @override
  State<AdminClassDetails> createState() => _AdminClassDetailsState();
}

class _AdminClassDetailsState extends State<AdminClassDetails> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic>? _classData;
  List<dynamic> _allUsers = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final classResponse = await http.get(
        Uri.parse(
          '$baseUrl/api/admin/classes/${widget.classId}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final usersResponse = await http.get(
        Uri.parse('$baseUrl/api/admin/users'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (classResponse.statusCode != 200) {
        final data = jsonDecode(classResponse.body);

        throw Exception(
          data['message'] ?? 'Failed to load class.',
        );
      }

      if (usersResponse.statusCode != 200) {
        final data = jsonDecode(usersResponse.body);

        throw Exception(
          data['message'] ?? 'Failed to load users.',
        );
      }

      final classData = jsonDecode(classResponse.body);

      final usersData = jsonDecode(usersResponse.body);

      setState(() {
        _classData = Map<String, dynamic>.from(classData);

        _allUsers = usersData is List ? usersData : [];
      });
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst(
              'Exception: ',
              '',
            );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> get _teachers {
    return _allUsers.where((user) {
      return user['role'] == 'Teacher' && user['status'] == 'Active';
    }).toList();
  }

  List<dynamic> get _availableStudents {
    return _allUsers.where((user) {
      return user['role'] == 'Student' &&
          user['status'] == 'Active' &&
          user['class_id'] != widget.classId;
    }).toList();
  }

  Future<void> _assignTeacher() async {
    if (_teachers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No active teachers are available.',
          ),
        ),
      );
      return;
    }

    int? selectedTeacherId;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Assign Teacher'),
              content: SizedBox(
                width: 420,
                child: DropdownButtonFormField<int>(
                  value: selectedTeacherId,
                  decoration: const InputDecoration(
                    labelText: 'Teacher',
                    border: OutlineInputBorder(),
                  ),
                  items: _teachers.map((teacher) {
                    return DropdownMenuItem<int>(
                      value: teacher['user_id'],
                      child: Text(
                        teacher['full_name'] ?? 'Unknown Teacher',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedTeacherId = value;
                    });
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      false,
                    );
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: selectedTeacherId == null
                      ? null
                      : () async {
                          final success = await _assignTeacherRequest(
                            selectedTeacherId!,
                          );

                          if (success && dialogContext.mounted) {
                            Navigator.pop(
                              dialogContext,
                              true,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF245E68),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Assign'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      await _loadData();
    }
  }

  Future<bool> _assignTeacherRequest(
    int teacherId,
  ) async {
    try {
      final response = await http.put(
        Uri.parse(
          '$baseUrl/api/admin/classes/'
          '${widget.classId}/teacher',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'teacher_id': teacherId,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Teacher assigned successfully.',
              ),
            ),
          );
        }

        return true;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message'] ?? 'Failed to assign teacher.',
            ),
          ),
        );
      }

      return false;
    } catch (error) {
      return false;
    }
  }

  Future<void> _removeTeacher() async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/api/admin/classes/'
        '${widget.classId}/teacher',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      },
    );

    if (response.statusCode == 200) {
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Teacher removed from class.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _addStudent() async {
    if (_availableStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No available students found.',
          ),
        ),
      );
      return;
    }

    int? selectedStudentId;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Student'),
              content: SizedBox(
                width: 420,
                child: DropdownButtonFormField<int>(
                  value: selectedStudentId,
                  decoration: const InputDecoration(
                    labelText: 'Student',
                    border: OutlineInputBorder(),
                  ),
                  items: _availableStudents.map((student) {
                    return DropdownMenuItem<int>(
                      value: student['user_id'],
                      child: Text(
                        '${student['full_name']} '
                        '(${student['student_number']})',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedStudentId = value;
                    });
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      false,
                    );
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: selectedStudentId == null
                      ? null
                      : () async {
                          final success = await _assignStudentRequest(
                            selectedStudentId!,
                          );

                          if (success && dialogContext.mounted) {
                            Navigator.pop(
                              dialogContext,
                              true,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF245E68),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      await _loadData();
    }
  }

  Future<bool> _assignStudentRequest(
    int studentId,
  ) async {
    try {
      final response = await http.put(
        Uri.parse(
          '$baseUrl/api/admin/classes/'
          '${widget.classId}/students/$studentId',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Student assigned successfully.',
              ),
            ),
          );
        }

        return true;
      }

      return false;
    } catch (error) {
      return false;
    }
  }

  Future<void> _removeStudent(
    dynamic student,
  ) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/api/admin/classes/'
        '${widget.classId}/students/'
        '${student['user_id']}',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      },
    );

    if (response.statusCode == 200) {
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Student removed from class.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFAF5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFBFAF5),
        elevation: 0,
        title: const Text(
          'Class Details',
          style: TextStyle(
            color: Color(0xFF171717),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF245E68),
        ),
      );
    }

    if (_errorMessage != null || _classData == null) {
      return Center(
        child: Text(
          _errorMessage ?? 'Unable to load class.',
        ),
      );
    }

    final students = (_classData!['students'] as List?) ?? [];

    final teacherName = _classData!['teacher_name']?.toString();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 900,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_classData!['grade_level']} - '
                    '${_classData!['section']}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'School Year '
                    '${_classData!['school_year']}',
                    style: const TextStyle(
                      color: Color(0xFF6F6B68),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _buildTeacherCard(
                    teacherName,
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Students (${students.length})',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _addStudent,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Student'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xFF245E68,
                          ),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (students.isEmpty)
                    _emptyStudents()
                  else
                    ...students.map(
                      (student) => _studentCard(student),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeacherCard(
    String? teacherName,
  ) {
    final hasTeacher = teacherName != null && teacherName.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE6E0D5),
        ),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFE8F0F1),
            child: Icon(
              Icons.person_outline,
              color: Color(0xFF245E68),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Class Teacher',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6F6B68),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasTeacher ? teacherName : 'No teacher assigned',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (hasTeacher)
            TextButton(
              onPressed: _removeTeacher,
              child: const Text(
                'Remove',
                style: TextStyle(
                  color: Colors.redAccent,
                ),
              ),
            ),
          const SizedBox(width: 6),
          ElevatedButton(
            onPressed: _assignTeacher,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF245E68),
              foregroundColor: Colors.white,
            ),
            child: Text(
              hasTeacher ? 'Change' : 'Assign Teacher',
            ),
          ),
        ],
      ),
    );
  }

  Widget _studentCard(dynamic student) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE6E0D5),
        ),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFF3F0E9),
            child: Icon(
              Icons.school_outlined,
              color: Color(0xFF245E68),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student['full_name'] ?? 'Unknown Student',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  student['student_number'] ?? '',
                  style: const TextStyle(
                    color: Color(0xFF6F6B68),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _removeStudent(student),
            tooltip: 'Remove from class',
            icon: const Icon(
              Icons.remove_circle_outline,
              color: Colors.redAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyStudents() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE6E0D5),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.groups_outlined,
            size: 42,
            color: Color(0xFF9B9691),
          ),
          SizedBox(height: 12),
          Text(
            'No students assigned yet.',
            style: TextStyle(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
