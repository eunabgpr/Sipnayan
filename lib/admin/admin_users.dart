import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'admin_teacher_classes.dart';

class AdminUsers extends StatefulWidget {
  final String token;

  const AdminUsers({
    super.key,
    required this.token,
  });

  @override
  State<AdminUsers> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<AdminUsers> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  bool _isLoading = true;
  String? _errorMessage;

  List<dynamic> _users = [];
  List<dynamic> _classes = [];

  String _search = '';
  String _roleFilter = 'All';
  String _statusFilter = 'All';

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
      await Future.wait([
        _fetchUsers(),
        _fetchClasses(),
      ]);
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Unable to connect to the server.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchUsers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/users'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (mounted) {
        setState(() {
          _users = data is List ? data : [];
        });
      }

      return;
    }

    final data = jsonDecode(response.body);

    throw Exception(
      data['message'] ?? 'Failed to load users.',
    );
  }

  Future<void> _fetchClasses() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/classes'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (mounted) {
        setState(() {
          _classes = data is List ? data : [];
        });
      }

      return;
    }

    final data = jsonDecode(response.body);

    throw Exception(
      data['message'] ?? 'Failed to load classes.',
    );
  }

  List<dynamic> get _filteredUsers {
    return _users.where((user) {
      final name = (user['full_name'] ?? '').toString().toLowerCase();

      final number = (user['student_number'] ?? '').toString().toLowerCase();

      final role = (user['role'] ?? '').toString();

      final status = (user['status'] ?? '').toString();

      final query = _search.trim().toLowerCase();

      final matchesSearch = name.contains(query) || number.contains(query);

      final matchesRole = _roleFilter == 'All' || role == _roleFilter;

      final matchesStatus = _statusFilter == 'All' || status == _statusFilter;

      return matchesSearch && matchesRole && matchesStatus;
    }).toList();
  }

  String _classNameFromId(dynamic classId) {
    if (classId == null) {
      return 'No class';
    }

    for (final classItem in _classes) {
      if (classItem['class_id'].toString() == classId.toString()) {
        return '${classItem['grade_level']} - '
            '${classItem['section']}';
      }
    }

    return 'Class $classId';
  }

  Future<void> _showCreateUserDialog() async {
    final studentNumberController = TextEditingController();

    final fullNameController = TextEditingController();

    final passwordController = TextEditingController();

    String selectedRole = 'Student';
    int? selectedClassId;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add User'),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: studentNumberController,
                        decoration: const InputDecoration(
                          labelText: 'Student / Employee Number',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: fullNameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Role',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Student',
                            child: Text('Student'),
                          ),
                          DropdownMenuItem(
                            value: 'Teacher',
                            child: Text('Teacher'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          setDialogState(() {
                            selectedRole = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int?>(
                        initialValue: selectedClassId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Class',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text(
                              'No class assigned',
                            ),
                          ),
                          ..._classes.map(
                            (classItem) {
                              return DropdownMenuItem<int?>(
                                value: classItem['class_id'],
                                child: Text(
                                  '${classItem['grade_level']} - '
                                  '${classItem['section']} '
                                  '(${classItem['school_year']})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            },
                          ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedClassId = value;
                          });
                        },
                      ),
                    ],
                  ),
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
                  onPressed: () async {
                    final studentNumber = studentNumberController.text.trim();

                    final fullName = fullNameController.text.trim();

                    final password = passwordController.text.trim();

                    if (studentNumber.isEmpty ||
                        fullName.isEmpty ||
                        password.isEmpty) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please complete all required fields.',
                          ),
                        ),
                      );

                      return;
                    }

                    final success = await _createUser(
                      studentNumber: studentNumber,
                      fullName: fullName,
                      password: password,
                      role: selectedRole,
                      classId: selectedClassId,
                    );

                    if (success && dialogContext.mounted) {
                      Navigator.pop(
                        dialogContext,
                        true,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(
                      0xFF245E68,
                    ),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );

    studentNumberController.dispose();
    fullNameController.dispose();
    passwordController.dispose();

    if (result == true) {
      await _loadData();
    }
  }

  Future<bool> _createUser({
    required String studentNumber,
    required String fullName,
    required String password,
    required String role,
    int? classId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(
          '$baseUrl/api/admin/users',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'student_number': studentNumber,
          'full_name': fullName,
          'password': password,
          'role': role,
          'class_id': classId,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'User created successfully.',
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
              data['message'] ?? 'Failed to create user.',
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

  Future<void> _showEditUserDialog(
    dynamic user,
  ) async {
    final studentNumberController = TextEditingController(
      text: user['student_number']?.toString() ?? '',
    );

    final fullNameController = TextEditingController(
      text: user['full_name']?.toString() ?? '',
    );

    String selectedRole = user['role']?.toString() ?? 'Student';

    String selectedStatus = user['status']?.toString() ?? 'Active';

    int? selectedClassId;

    if (user['class_id'] != null) {
      selectedClassId = int.tryParse(
        user['class_id'].toString(),
      );
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit User'),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: studentNumberController,
                        decoration: const InputDecoration(
                          labelText: 'Student / Employee Number',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(
                        height: 14,
                      ),
                      TextField(
                        controller: fullNameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(
                        height: 14,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Role',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Student',
                            child: Text(
                              'Student',
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Teacher',
                            child: Text(
                              'Teacher',
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          setDialogState(() {
                            selectedRole = value;
                          });
                        },
                      ),
                      const SizedBox(
                        height: 14,
                      ),
                      DropdownButtonFormField<int?>(
                        initialValue: selectedClassId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Class',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text(
                              'No class assigned',
                            ),
                          ),
                          ..._classes.map(
                            (classItem) {
                              return DropdownMenuItem<int?>(
                                value: classItem['class_id'],
                                child: Text(
                                  '${classItem['grade_level']} - '
                                  '${classItem['section']} '
                                  '(${classItem['school_year']})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            },
                          ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedClassId = value;
                          });
                        },
                      ),
                      const SizedBox(
                        height: 14,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Active',
                            child: Text(
                              'Active',
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Inactive',
                            child: Text(
                              'Inactive',
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          setDialogState(() {
                            selectedStatus = value;
                          });
                        },
                      ),
                    ],
                  ),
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
                  onPressed: () async {
                    final success = await _updateUser(
                      userId: user['user_id'],
                      studentNumber: studentNumberController.text.trim(),
                      fullName: fullNameController.text.trim(),
                      role: selectedRole,
                      classId: selectedClassId,
                      status: selectedStatus,
                    );

                    if (success && dialogContext.mounted) {
                      Navigator.pop(
                        dialogContext,
                        true,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(
                      0xFF245E68,
                    ),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    studentNumberController.dispose();
    fullNameController.dispose();

    if (result == true) {
      await _loadData();
    }
  }

  Future<bool> _updateUser({
    required dynamic userId,
    required String studentNumber,
    required String fullName,
    required String role,
    required String status,
    int? classId,
  }) async {
    if (studentNumber.isEmpty || fullName.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Student/employee number and full name are required.',
            ),
          ),
        );
      }

      return false;
    }

    try {
      final response = await http.put(
        Uri.parse(
          '$baseUrl/api/admin/users/$userId',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'student_number': studentNumber,
          'full_name': fullName,
          'role': role,
          'class_id': classId,
          'status': status,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'User updated successfully.',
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
              data['message'] ?? 'Failed to update user.',
            ),
          ),
        );
      }

      return false;
    } catch (error) {
      return false;
    }
  }

  Future<void> _toggleStatus(
    dynamic user,
  ) async {
    final currentStatus = (user['status'] ?? 'Active').toString();

    final newStatus = currentStatus == 'Active' ? 'Inactive' : 'Active';

    try {
      final response = await http.patch(
        Uri.parse(
          '$baseUrl/api/admin/users/'
          '${user['user_id']}/status',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'status': newStatus,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'User status updated.',
              ),
            ),
          );
        }

        await _loadData();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Failed to update status.',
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

  Future<void> _deleteUser(
    dynamic user,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete User'),
          content: Text(
            'Permanently delete '
            '${user['full_name']}?',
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
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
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
          '$baseUrl/api/admin/users/'
          '${user['user_id']}',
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
                data['message'] ?? 'User deleted successfully.',
              ),
            ),
          );
        }

        await _loadData();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Failed to delete user.',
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
  Widget build(
    BuildContext context,
  ) {
    final users = _filteredUsers;

    return Scaffold(
      backgroundColor: const Color(0xFFFBFAF5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFBFAF5),
        elevation: 0,
        title: const Text(
          'User Management',
          style: TextStyle(
            color: Color(0xFF171717),
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(
              Icons.refresh,
              color: Color(0xFF245E68),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateUserDialog,
        backgroundColor: const Color(0xFF245E68),
        foregroundColor: Colors.white,
        icon: const Icon(
          Icons.person_add_alt_1,
        ),
        label: const Text('Add User'),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF245E68),
              ),
            )
          : _errorMessage != null
              ? _buildError()
              : RefreshIndicator(
                  onRefresh: _loadData,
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
                              _buildFilters(),
                              const SizedBox(
                                height: 24,
                              ),
                              Text(
                                '${users.length} users',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(
                                    0xFF6F6B68,
                                  ),
                                ),
                              ),
                              const SizedBox(
                                height: 12,
                              ),
                              if (users.isEmpty)
                                _buildEmptyState()
                              else
                                ...users.map(
                                  (user) => _buildUserCard(
                                    user,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildFilters() {
    return Column(
      children: [
        TextField(
          onChanged: (value) {
            setState(() {
              _search = value;
            });
          },
          decoration: InputDecoration(
            hintText: 'Search name or student/employee number...',
            prefixIcon: const Icon(
              Icons.search,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(
                14,
              ),
              borderSide: const BorderSide(
                color: Color(0xFFE6E0D5),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(
                14,
              ),
              borderSide: const BorderSide(
                color: Color(0xFFE6E0D5),
              ),
            ),
          ),
        ),
        const SizedBox(
          height: 12,
        ),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _roleFilter,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'All',
                    child: Text(
                      'All Roles',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Student',
                    child: Text(
                      'Students',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Teacher',
                    child: Text(
                      'Teachers',
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }

                  setState(() {
                    _roleFilter = value;
                  });
                },
              ),
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _statusFilter,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'All',
                    child: Text(
                      'All Status',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Active',
                    child: Text(
                      'Active',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Inactive',
                    child: Text(
                      'Inactive',
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }

                  setState(() {
                    _statusFilter = value;
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUserCard(
    dynamic user,
  ) {
    final role = (user['role'] ?? '').toString();

    final status = (user['status'] ?? '').toString();

    final className = _classNameFromId(
      user['class_id'],
    );

    return Container(
      margin: const EdgeInsets.only(
        bottom: 12,
      ),
      padding: const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: const Color(
            0xFFE6E0D5,
          ),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(
              0xFF245E68,
            ).withOpacity(
              0.10,
            ),
            child: Icon(
              role == 'Teacher' ? Icons.person_outline : Icons.school_outlined,
              color: const Color(
                0xFF245E68,
              ),
            ),
          ),
          const SizedBox(
            width: 16,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['full_name'] ?? 'Unknown User',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(
                      0xFF171717,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  user['student_number'] ?? '',
                  style: const TextStyle(
                    color: Color(
                      0xFF6F6B68,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 6,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _chip(role),
                    _chip(status),
                    if (user['class_id'] != null)
                      _chip(
                        className,
                      ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _showEditUserDialog(
                  user,
                );
              }

              if (value == 'classes') {
                final teacherId = int.tryParse(user['user_id'].toString());
                if (teacherId != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminTeacherClassesScreen(
                        token: widget.token,
                        initialTeacherId: teacherId,
                      ),
                    ),
                  ).then((_) => _loadData());
                }
              }

              if (value == 'status') {
                _toggleStatus(
                  user,
                );
              }

              if (value == 'delete') {
                _deleteUser(
                  user,
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                    ),
                    SizedBox(
                      width: 10,
                    ),
                    Text(
                      'Edit',
                    ),
                  ],
                ),
              ),
              if (role == 'Teacher')
                const PopupMenuItem(
                  value: 'classes',
                  child: Row(
                    children: [
                      Icon(
                        Icons.class_outlined,
                      ),
                      SizedBox(
                        width: 10,
                      ),
                      Text(
                        'Manage Classes',
                      ),
                    ],
                  ),
                ),
              PopupMenuItem(
                value: 'status',
                child: Row(
                  children: [
                    Icon(
                      status == 'Active'
                          ? Icons.pause_circle_outline
                          : Icons.check_circle_outline,
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    Text(
                      status == 'Active' ? 'Deactivate' : 'Activate',
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                    ),
                    SizedBox(
                      width: 10,
                    ),
                    Text(
                      'Delete',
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

  Widget _chip(
    String text,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: const Color(
          0xFFF3F0E9,
        ),
        borderRadius: BorderRadius.circular(
          20,
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(
            0xFF54504D,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        40,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: const Color(
            0xFFE6E0D5,
          ),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.people_outline,
            size: 48,
            color: Color(
              0xFF9B9691,
            ),
          ),
          SizedBox(
            height: 14,
          ),
          Text(
            'No users found.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(
          24,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.redAccent,
            ),
            const SizedBox(
              height: 14,
            ),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(
              height: 16,
            ),
            ElevatedButton(
              onPressed: _loadData,
              child: const Text(
                'Try Again',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
