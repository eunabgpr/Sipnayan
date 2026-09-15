import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminClasses extends StatefulWidget {
  final String token;

  const AdminClasses({
    super.key,
    required this.token,
  });

  @override
  State<AdminClasses> createState() => _AdminClassesState();
}

class _AdminClassesState extends State<AdminClasses> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  bool _isLoading = true;
  String? _errorMessage;

  List<dynamic> _classes = [];
  List<dynamic> _users = [];

  @override
  void initState() {
    super.initState();
    _fetchClasses();
  }

  Future<void> _fetchClasses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/classes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          _classes = data is List ? data : [];
        });

        final usersResponse = await http.get(
          Uri.parse('$baseUrl/api/admin/users'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${widget.token}',
          },
        );

        if (usersResponse.statusCode == 200) {
          final usersData = jsonDecode(usersResponse.body);
          setState(() {
            _users = usersData is List ? usersData : [];
          });
        }
      } else {
        final data = jsonDecode(response.body);

        setState(() {
          _errorMessage = data['message'] ?? 'Failed to load classes.';
        });
      }
    } catch (error) {
      setState(() {
        _errorMessage = 'Unable to connect to the server.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> get _activeTeachers {
    return _users.where((user) {
      return user['role'] == 'Teacher' && user['status'] == 'Active';
    }).toList();
  }

  Future<void> _assignTeacherToClass(dynamic classItem) async {
    if (_activeTeachers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active teachers are available.')),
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
              title: Text(
                'Assign Teacher to ${classItem['grade_level']} - ${classItem['section']}',
              ),
              content: SizedBox(
                width: 420,
                child: DropdownButtonFormField<int>(
                  initialValue: selectedTeacherId,
                  decoration: const InputDecoration(
                    labelText: 'Teacher',
                    border: OutlineInputBorder(),
                  ),
                  items: _activeTeachers.map((teacher) {
                    return DropdownMenuItem<int>(
                      value: int.tryParse(teacher['user_id'].toString()),
                      child:
                          Text(teacher['full_name']?.toString() ?? 'Teacher'),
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
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: selectedTeacherId == null
                      ? null
                      : () async {
                          final response = await http.put(
                            Uri.parse(
                              '$baseUrl/api/admin/classes/${classItem['class_id']}/teacher',
                            ),
                            headers: {
                              'Content-Type': 'application/json',
                              'Authorization': 'Bearer ${widget.token}',
                            },
                            body: jsonEncode({
                              'teacher_id': selectedTeacherId,
                            }),
                          );

                          if (!dialogContext.mounted) return;

                          if (response.statusCode == 200) {
                            Navigator.pop(dialogContext, true);
                          } else {
                            final data = jsonDecode(response.body);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  data['message'] ?? 'Assignment failed.',
                                ),
                              ),
                            );
                          }
                        },
                  child: const Text('Assign'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      await _fetchClasses();
    }
  }

  Future<void> _showClassForm({
    dynamic existingClass,
  }) async {
    final gradeController = TextEditingController(
      text: existingClass?['grade_level']?.toString() ?? '',
    );

    final sectionController = TextEditingController(
      text: existingClass?['section']?.toString() ?? '',
    );

    final schoolYearController = TextEditingController(
      text: existingClass?['school_year']?.toString() ?? '',
    );

    final isEditing = existingClass != null;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            isEditing ? 'Edit Class' : 'Create Class',
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: gradeController,
                  decoration: const InputDecoration(
                    labelText: 'Grade Level',
                    hintText: 'Example: Grade 10',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: sectionController,
                  decoration: const InputDecoration(
                    labelText: 'Section',
                    hintText: 'Example: Rizal',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: schoolYearController,
                  decoration: const InputDecoration(
                    labelText: 'School Year',
                    hintText: 'Example: 2026-2027',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final grade = gradeController.text.trim();

                final section = sectionController.text.trim();

                final schoolYear = schoolYearController.text.trim();

                if (grade.isEmpty || section.isEmpty || schoolYear.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please complete all fields.',
                      ),
                    ),
                  );

                  return;
                }

                final success = isEditing
                    ? await _updateClass(
                        classId: existingClass['class_id'],
                        gradeLevel: grade,
                        section: section,
                        schoolYear: schoolYear,
                      )
                    : await _createClass(
                        gradeLevel: grade,
                        section: section,
                        schoolYear: schoolYear,
                      );

                if (success && dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF245E68),
                foregroundColor: Colors.white,
              ),
              child: Text(
                isEditing ? 'Save' : 'Create',
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _fetchClasses();
    }
  }

  Future<bool> _createClass({
    required String gradeLevel,
    required String section,
    required String schoolYear,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/classes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'grade_level': gradeLevel,
          'section': section,
          'school_year': schoolYear,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Class created successfully.',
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
              data['message'] ?? 'Failed to create class.',
            ),
          ),
        );
      }

      return false;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to connect to the server.',
            ),
          ),
        );
      }

      return false;
    }
  }

  Future<bool> _updateClass({
    required int classId,
    required String gradeLevel,
    required String section,
    required String schoolYear,
  }) async {
    try {
      final response = await http.put(
        Uri.parse(
          '$baseUrl/api/admin/classes/$classId',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'grade_level': gradeLevel,
          'section': section,
          'school_year': schoolYear,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Class updated successfully.',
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
              data['message'] ?? 'Failed to update class.',
            ),
          ),
        );
      }

      return false;
    } catch (error) {
      return false;
    }
  }

  Future<void> _deleteClass(
    dynamic classItem,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Class'),
          content: Text(
            'Delete ${classItem['grade_level']} - '
            '${classItem['section']}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      final response = await http.delete(
        Uri.parse(
          '$baseUrl/api/admin/classes/'
          '${classItem['class_id']}',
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
                data['message'] ?? 'Class deleted successfully.',
              ),
            ),
          );
        }

        await _fetchClasses();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Failed to delete class.',
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to connect to the server.',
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
          'Class Management',
          style: TextStyle(
            color: Color(0xFF171717),
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _fetchClasses,
            icon: const Icon(
              Icons.refresh,
              color: Color(0xFF245E68),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showClassForm(),
        backgroundColor: const Color(0xFF245E68),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Create Class'),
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

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 50,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 14),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchClasses,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchClasses,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          100,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1000,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Classes',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Create classes and manage their assignments.',
                    style: TextStyle(
                      color: Color(0xFF6F6B68),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_classes.isEmpty)
                    _buildEmptyState()
                  else
                    ..._classes.map(
                      (classItem) => _buildClassCard(classItem),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassCard(
    dynamic classItem,
  ) {
    final teacherName = classItem['teacher_name']?.toString();

    final studentCount = classItem['student_count'] ?? 0;

    return Container(
      margin: const EdgeInsets.only(
        bottom: 14,
      ),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE6E0D5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF245E68).withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.class_outlined,
              color: Color(0xFF245E68),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${classItem['grade_level']} - '
                  '${classItem['section']}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF171717),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'School Year: '
                  '${classItem['school_year']}',
                  style: const TextStyle(
                    color: Color(0xFF6F6B68),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _infoChip(
                      teacherName == null || teacherName.isEmpty
                          ? 'No teacher assigned'
                          : teacherName,
                      Icons.person_outline,
                    ),
                    _infoChip(
                      '$studentCount students',
                      Icons.groups_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _showClassForm(
                  existingClass: classItem,
                );
              }

              if (value == 'assign_teacher') {
                _assignTeacherToClass(classItem);
              }

              if (value == 'delete') {
                _deleteClass(classItem);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'assign_teacher',
                child: Row(
                  children: [
                    Icon(Icons.person_add_alt_1_outlined),
                    SizedBox(width: 10),
                    Text('Assign Teacher'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined),
                    SizedBox(width: 10),
                    Text('Edit Class'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Delete Class',
                      style: TextStyle(
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(
    String text,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F0E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: const Color(0xFF6F6B68),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF54504D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE6E0D5),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.class_outlined,
            size: 50,
            color: Color(0xFF9B9691),
          ),
          SizedBox(height: 14),
          Text(
            'No classes yet.',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Create your first class to begin assigning teachers and students.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF6F6B68),
            ),
          ),
        ],
      ),
    );
  }
}
