import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const Color studentPageBackground = Color(0xFFFBFAF5);
const Color studentPageSurface = Color(0xFFFFFFFF);
const Color studentPageBorder = Color(0xFFE6E0D5);

const Color studentPagePrimary = Color(0xFF245E68);
const Color studentPageSecondary = Color(0xFFF2A11F);
const Color studentPageRed = Color(0xFFB42335);

const Color studentPageText = Color(0xFF171717);
const Color studentPageMuted = Color(0xFF6F6B68);
const Color studentPageSoft = Color(0xFFF3EFE7);

class TeacherStudents extends StatefulWidget {
  final String token;
  final int? classId;

  const TeacherStudents({
    super.key,
    required this.token,
    this.classId,
  });

  @override
  State<TeacherStudents> createState() => _TeacherStudentsState();
}

class _TeacherStudentsState extends State<TeacherStudents> {
  bool _isLoading = true;
  String? _errorMessage;

  List<_TeacherStudent> _students = [];
  String _searchQuery = '';

  final TextEditingController _searchController = TextEditingController();

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  List<_TeacherStudent> get _filteredStudents {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return _students;
    }

    return _students.where((student) {
      return student.fullName.toLowerCase().contains(query) ||
          student.studentNumber.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchStudents() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/api/teacher/students',
      ).replace(
        queryParameters: {
          if (widget.classId != null) 'class_id': widget.classId.toString(),
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final dynamic decodedBody = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        throw Exception(
          message ?? 'Unable to load students.',
        );
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception(
          'Invalid students response.',
        );
      }

      final rawStudents = decodedBody['students'];

      if (rawStudents is! List) {
        throw Exception(
          'Student list is missing.',
        );
      }

      final students = rawStudents.whereType<Map>().map((item) {
        final data = Map<String, dynamic>.from(item);

        return _TeacherStudent(
          userId: _toInt(
            data['user_id'],
          ),
          studentNumber: data['student_number']?.toString() ?? '',
          fullName: data['full_name']?.toString() ?? 'Student',
          status: data['status']?.toString() ?? 'Inactive',
          currentLevel: _toInt(
            data['current_level'],
            defaultValue: 1,
          ),
          totalXp: _toInt(
            data['total_exp'],
          ),
          completedPractices: _toInt(
            data['completed_practices'],
          ),
          totalQuestions: _toInt(
            data['total_questions_answered'],
          ),
          correctAnswers: _toInt(
            data['correct_answers'],
          ),
          accuracy: _toDouble(
            data['accuracy'],
          ),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _students = students;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst(
              'Exception: ',
              '',
            );

        _isLoading = false;
      });
    }
  }

  int _toInt(
    dynamic value, {
    int defaultValue = 0,
  }) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        defaultValue;
  }

  double _toDouble(
    dynamic value, {
    double defaultValue = 0,
  }) {
    if (value is double) return value;
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        defaultValue;
  }

  void _openStudentDetails(
    _TeacherStudent student,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _StudentDetailsSheet(
          student: student,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: studentPageBackground,
      appBar: AppBar(
        backgroundColor: studentPageBackground,
        surfaceTintColor: studentPageBackground,
        elevation: 0,
        title: const Text(
          'Students',
          style: TextStyle(
            color: studentPageText,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh students',
            onPressed: _isLoading ? null : _fetchStudents,
            icon: const Icon(
              Icons.refresh_rounded,
              color: studentPagePrimary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchStudents,
          color: studentPagePrimary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  8,
                  18,
                  24,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 760,
                      ),
                      child: _buildContent(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const SizedBox(
        height: 500,
        child: Center(
          child: CircularProgressIndicator(
            color: studentPagePrimary,
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return _StudentsErrorState(
        message: _errorMessage!,
        onRetry: _fetchStudents,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSummaryCard(),
        const SizedBox(height: 16),
        _buildSearchField(),
        const SizedBox(height: 16),
        Text(
          '${_filteredStudents.length} student${_filteredStudents.length == 1 ? '' : 's'}',
          style: const TextStyle(
            color: studentPageText,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (_filteredStudents.isEmpty)
          const _EmptyStudentsState()
        else
          for (final student in _filteredStudents) ...[
            _StudentCard(
              student: student,
              onTap: () {
                _openStudentDetails(
                  student,
                );
              },
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildSummaryCard() {
    final activeStudents = _students
        .where(
          (student) => student.status.toLowerCase() == 'active',
        )
        .length;

    final totalXp = _students.fold<int>(
      0,
      (sum, student) => sum + student.totalXp,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: studentPagePrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryMetric(
              value: '${_students.length}',
              label: 'Total Students',
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryMetric(
              value: '$activeStudents',
              label: 'Active',
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryMetric(
              value: '$totalXp',
              label: 'Combined XP',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Search by name or student number',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: studentPagePrimary,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },
                icon: const Icon(
                  Icons.close_rounded,
                ),
              ),
        filled: true,
        fillColor: studentPageSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: studentPageBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: studentPageBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: studentPagePrimary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _TeacherStudent {
  final int userId;
  final String studentNumber;
  final String fullName;
  final String status;
  final int currentLevel;
  final int totalXp;
  final int completedPractices;
  final int totalQuestions;
  final int correctAnswers;
  final double accuracy;

  const _TeacherStudent({
    required this.userId,
    required this.studentNumber,
    required this.fullName,
    required this.status,
    required this.currentLevel,
    required this.totalXp,
    required this.completedPractices,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.accuracy,
  });

  String get initial {
    final name = fullName.trim();

    if (name.isEmpty) {
      return 'S';
    }

    return name[0].toUpperCase();
  }
}

class _StudentCard extends StatelessWidget {
  final _TeacherStudent student;
  final VoidCallback onTap;

  const _StudentCard({
    required this.student,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = student.status.toLowerCase() == 'active';

    return Material(
      color: studentPageSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: studentPageBorder,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: studentPageSoft,
                      borderRadius: BorderRadius.circular(
                        15,
                      ),
                    ),
                    child: Text(
                      student.initial,
                      style: const TextStyle(
                        color: studentPagePrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 12,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: studentPageText,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(
                          height: 3,
                        ),
                        Text(
                          student.studentNumber,
                          style: const TextStyle(
                            color: studentPageMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(
                              0xFFE8F5EE,
                            )
                          : const Color(
                              0xFFFFEEEE,
                            ),
                      borderRadius: BorderRadius.circular(
                        999,
                      ),
                    ),
                    child: Text(
                      student.status,
                      style: TextStyle(
                        color: isActive ? studentPagePrimary : studentPageRed,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _StudentMetric(
                      label: 'Level',
                      value: '${student.currentLevel}',
                      color: studentPagePrimary,
                    ),
                  ),
                  Expanded(
                    child: _StudentMetric(
                      label: 'XP',
                      value: '${student.totalXp}',
                      color: studentPageSecondary,
                    ),
                  ),
                  Expanded(
                    child: _StudentMetric(
                      label: 'Practices',
                      value: '${student.completedPractices}',
                      color: studentPageRed,
                    ),
                  ),
                  Expanded(
                    child: _StudentMetric(
                      label: 'Accuracy',
                      value: '${student.accuracy.toStringAsFixed(0)}%',
                      color: const Color(
                        0xFF7C3AED,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StudentMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: studentPageMuted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _StudentDetailsSheet extends StatelessWidget {
  final _TeacherStudent student;

  const _StudentDetailsSheet({
    required this.student,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (
        context,
        scrollController,
      ) {
        return Container(
          decoration: const BoxDecoration(
            color: studentPageBackground,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(26),
            ),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(
              20,
              12,
              20,
              28,
            ),
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: studentPageBorder,
                    borderRadius: BorderRadius.circular(
                      999,
                    ),
                  ),
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              Container(
                width: 70,
                height: 70,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: studentPagePrimary,
                  borderRadius: BorderRadius.circular(
                    20,
                  ),
                ),
                child: Text(
                  student.initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(
                height: 14,
              ),
              Text(
                student.fullName,
                style: const TextStyle(
                  color: studentPageText,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(
                height: 4,
              ),
              Text(
                student.studentNumber,
                style: const TextStyle(
                  color: studentPageMuted,
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              _DetailsCard(
                rows: [
                  _DetailRowData(
                    label: 'Status',
                    value: student.status,
                  ),
                  _DetailRowData(
                    label: 'Current Level',
                    value: '${student.currentLevel}',
                  ),
                  _DetailRowData(
                    label: 'Total XP',
                    value: '${student.totalXp}',
                  ),
                  _DetailRowData(
                    label: 'Completed Practices',
                    value: '${student.completedPractices}',
                  ),
                  _DetailRowData(
                    label: 'Total Questions',
                    value: '${student.totalQuestions}',
                  ),
                  _DetailRowData(
                    label: 'Correct Answers',
                    value: '${student.correctAnswers}',
                  ),
                  _DetailRowData(
                    label: 'Accuracy',
                    value: '${student.accuracy.toStringAsFixed(0)}%',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DetailsCard extends StatelessWidget {
  final List<_DetailRowData> rows;

  const _DetailsCard({
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: studentPageSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: studentPageBorder,
        ),
      ),
      child: Column(
        children: [
          for (int index = 0; index < rows.length; index++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[index].label,
                      style: const TextStyle(
                        color: studentPageMuted,
                      ),
                    ),
                  ),
                  Text(
                    rows[index].value,
                    style: const TextStyle(
                      color: studentPageText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (index < rows.length - 1)
              const Divider(
                height: 1,
              ),
          ],
        ],
      ),
    );
  }
}

class _DetailRowData {
  final String label;
  final String value;

  const _DetailRowData({
    required this.label,
    required this.value,
  });
}

class _SummaryMetric extends StatelessWidget {
  final String value;
  final String label;

  const _SummaryMetric({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(
              0.80,
            ),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _SummaryDivider extends StatelessWidget {
  const _SummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 42,
      color: Colors.white.withOpacity(
        0.18,
      ),
    );
  }
}

class _EmptyStudentsState extends StatelessWidget {
  const _EmptyStudentsState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: studentPageSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: studentPageBorder,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 48,
            color: studentPageMuted,
          ),
          SizedBox(height: 10),
          Text(
            'No students found',
            style: TextStyle(
              color: studentPageText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Try another search or assign students to this class.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: studentPageMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentsErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _StudentsErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: studentPageSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF0CDD2),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 46,
            color: studentPageRed,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load students',
            style: TextStyle(
              color: studentPageText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: studentPageMuted,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: studentPagePrimary,
            ),
            icon: const Icon(
              Icons.refresh_rounded,
            ),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
