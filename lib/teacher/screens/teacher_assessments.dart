import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const _background = Color(0xFFFBFAF5);
const _surface = Colors.white;
const _primary = Color(0xFF245E68);
const _text = Color(0xFF171717);
const _muted = Color(0xFF6F6B68);
const _border = Color(0xFFE6E0D5);

String get _baseUrl => kIsWeb
    ? 'https://sipnayan-backend-production.up.railway.app'
    : 'http://10.0.2.2:3000';

double _number(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0;

int _integer(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;

String _dateLabel(dynamic value) {
  if (value == null) return 'No activity yet';
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return 'Unknown date';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

class TeacherAssessments extends StatefulWidget {
  final String token;
  final int? classId;

  const TeacherAssessments({
    super.key,
    required this.token,
    this.classId,
  });

  @override
  State<TeacherAssessments> createState() => _TeacherAssessmentsState();
}

class _TeacherAssessmentsState extends State<TeacherAssessments> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _students = [];
  String _search = '';
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _fetchAssessments();
  }

  Future<void> _fetchAssessments() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final uri = Uri.parse('$_baseUrl/api/teacher/assessments').replace(
        queryParameters: widget.classId == null
            ? null
            : {'class_id': widget.classId.toString()},
      );
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
          'Cache-Control': 'no-cache',
        },
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200) {
        throw Exception(
          decoded['message'] ?? 'Failed to load student assessments.',
        );
      }

      if (!mounted) return;
      setState(() {
        _summary = Map<String, dynamic>.from(decoded['summary'] ?? {});
        _students = (decoded['students'] as List? ?? [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _visibleStudents {
    final query = _search.trim().toLowerCase();
    return _students.where((student) {
      final matchesSearch = query.isEmpty ||
          student['full_name'].toString().toLowerCase().contains(query) ||
          student['student_number'].toString().toLowerCase().contains(query);
      final matchesFilter =
          _filter == 'All' || student['support_status']?.toString() == _filter;
      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchAssessments,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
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
    if (_loading) {
      return const SizedBox(
        height: 520,
        child: Center(child: CircularProgressIndicator(color: _primary)),
      );
    }

    if (_error != null) {
      return SizedBox(
        height: 520,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _fetchAssessments,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Student Assessment',
          style: TextStyle(
            color: _text,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Use practice and quiz performance to identify students who need support.',
          style: TextStyle(color: _muted, height: 1.4),
        ),
        const SizedBox(height: 18),
        _SummaryGrid(summary: _summary),
        const SizedBox(height: 18),
        TextField(
          onChanged: (value) => setState(() => _search = value),
          decoration: InputDecoration(
            hintText: 'Search student name or number',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: _surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _border),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              'All',
              'Needs Help',
              'Needs Monitoring',
              'Doing Well',
              'No Data',
            ].map((filter) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(filter),
                  selected: _filter == filter,
                  onSelected: (_) => setState(() => _filter = filter),
                  selectedColor: const Color(0xFFDCEBED),
                  side: const BorderSide(color: _border),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        if (_visibleStudents.isEmpty)
          const _EmptyState()
        else
          ..._visibleStudents.map(
            (student) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StudentAssessmentCard(
                student: student,
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => StudentAssessmentDetails(
                        token: widget.token,
                        studentId: _integer(student['user_id']),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final Map<String, dynamic> summary;

  const _SummaryGrid({required this.summary});

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Class Average',
        '${_number(summary['class_average']).toStringAsFixed(1)}%',
        Icons.trending_up,
        _primary
      ),
      (
        'Needs Help',
        '${_integer(summary['needs_help'])}',
        Icons.priority_high,
        const Color(0xFFB42335)
      ),
      (
        'Monitor',
        '${_integer(summary['needs_monitoring'])}',
        Icons.visibility_outlined,
        const Color(0xFFE28A13)
      ),
      (
        'Doing Well',
        '${_integer(summary['doing_well'])}',
        Icons.check_circle_outline,
        const Color(0xFF2E7D32)
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: items.map((item) {
            return SizedBox(
              width: width,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    Icon(item.$3, color: item.$4),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.$2,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w800)),
                          Text(item.$1,
                              style:
                                  const TextStyle(color: _muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _StudentAssessmentCard extends StatelessWidget {
  final Map<String, dynamic> student;
  final VoidCallback onTap;

  const _StudentAssessmentCard({required this.student, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = student['support_status']?.toString() ?? 'No Data';
    final weakArea = student['weakest_area'];
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFDCEBED),
                    foregroundColor: _primary,
                    child: Text(
                      student['full_name'].toString().trim().isEmpty
                          ? 'S'
                          : student['full_name']
                              .toString()
                              .trim()[0]
                              .toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(student['full_name']?.toString() ?? 'Student',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        Text(student['student_number']?.toString() ?? '',
                            style:
                                const TextStyle(color: _muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  _StatusBadge(status: status),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, color: _muted),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _Metric(
                      label: 'Overall',
                      value:
                          '${_number(student['overall_performance']).toStringAsFixed(1)}%'),
                  _Metric(
                      label: 'Practice',
                      value:
                          '${_number(student['practice_accuracy']).toStringAsFixed(1)}%'),
                  _Metric(
                      label: 'Quizzes',
                      value:
                          '${_number(student['quiz_average']).toStringAsFixed(1)}%'),
                ],
              ),
              if (weakArea is Map) ...[
                const SizedBox(height: 12),
                Text(
                  'Needs support: ${weakArea['subject']} • ${weakArea['topic']} (${_number(weakArea['accuracy']).toStringAsFixed(1)}%)',
                  style: const TextStyle(
                      color: Color(0xFF8E3B46),
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 8),
              Text('Last activity: ${_dateLabel(student['last_activity_at'])}',
                  style: const TextStyle(color: _muted, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: _primary)),
          Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Needs Help' => const Color(0xFFB42335),
      'Needs Monitoring' => const Color(0xFFE28A13),
      'Doing Well' => const Color(0xFF2E7D32),
      _ => _muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: const Column(
        children: [
          Icon(Icons.people_outline, size: 42, color: _muted),
          SizedBox(height: 10),
          Text('No students match this filter.',
              style: TextStyle(color: _muted)),
        ],
      ),
    );
  }
}

class StudentAssessmentDetails extends StatefulWidget {
  final String token;
  final int studentId;

  const StudentAssessmentDetails({
    super.key,
    required this.token,
    required this.studentId,
  });

  @override
  State<StudentAssessmentDetails> createState() =>
      _StudentAssessmentDetailsState();
}

class _StudentAssessmentDetailsState extends State<StudentAssessmentDetails> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      final response = await http.get(
        Uri.parse(
            '$_baseUrl/api/teacher/students/${widget.studentId}/assessment'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
          'Cache-Control': 'no-cache',
        },
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200) {
        throw Exception(decoded['message'] ?? 'Failed to load assessment.');
      }
      if (!mounted) return;
      setState(() {
        _data = Map<String, dynamic>.from(decoded);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Student Assessment'),
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _primary))
          : _error != null
              ? Center(child: Text(_error!, textAlign: TextAlign.center))
              : RefreshIndicator(
                  onRefresh: _fetchDetails,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
                    children: [_detailsContent()],
                  ),
                ),
    );
  }

  Widget _detailsContent() {
    final student = Map<String, dynamic>.from(_data['student'] ?? {});
    final assessment = Map<String, dynamic>.from(_data['assessment'] ?? {});
    final weak =
        (_data['topic_performance'] as List? ?? []).whereType<Map>().toList();
    final practice =
        (_data['practice_history'] as List? ?? []).whereType<Map>().toList();
    final quizzes =
        (_data['quiz_history'] as List? ?? []).whereType<Map>().toList();
    final incorrect = (_data['incorrect_quiz_answers'] as List? ?? [])
        .whereType<Map>()
        .toList();
    final recommendations = (assessment['recommendations'] as List? ?? []);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Panel(
              child: Row(
                children: [
                  const CircleAvatar(
                      radius: 25,
                      backgroundColor: Color(0xFFDCEBED),
                      child: Icon(Icons.person, color: _primary)),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(student['full_name']?.toString() ?? 'Student',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                        Text(student['student_number']?.toString() ?? '',
                            style: const TextStyle(color: _muted)),
                      ],
                    ),
                  ),
                  _StatusBadge(
                      status: assessment['support_status']?.toString() ??
                          'No Data'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Panel(
              child: Row(
                children: [
                  _Metric(
                      label: 'Overall',
                      value:
                          '${_number(assessment['overall_performance']).toStringAsFixed(1)}%'),
                  _Metric(
                      label: 'Practice',
                      value:
                          '${_number(assessment['practice_accuracy']).toStringAsFixed(1)}%'),
                  _Metric(
                      label: 'Quizzes',
                      value:
                          '${_number(assessment['quiz_average']).toStringAsFixed(1)}%'),
                ],
              ),
            ),
            if (recommendations.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _SectionTitle('Recommended Support'),
              _Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: recommendations
                      .map((item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.lightbulb_outline,
                                      size: 18, color: Color(0xFFE28A13)),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(item.toString())),
                                ]),
                          ))
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const _SectionTitle('Performance by Topic'),
            _Panel(
              child: weak.isEmpty
                  ? const Text('No topic data yet.',
                      style: TextStyle(color: _muted))
                  : Column(
                      children: weak.map((raw) {
                      final item = Map<String, dynamic>.from(raw);
                      final accuracy =
                          _number(item['accuracy']).clamp(0, 100).toDouble();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                    child: Text(
                                        '${item['subject']} • ${item['topic']}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600))),
                                Text('${accuracy.toStringAsFixed(1)}%',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ]),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                  value: accuracy / 100,
                                  color: accuracy < 60
                                      ? const Color(0xFFB42335)
                                      : _primary,
                                  backgroundColor: const Color(0xFFECE8DF)),
                            ]),
                      );
                    }).toList()),
            ),
            const SizedBox(height: 16),
            const _SectionTitle('Recent Practice'),
            _HistoryPanel(items: practice, isQuiz: false),
            const SizedBox(height: 16),
            const _SectionTitle('Quiz Results'),
            _HistoryPanel(items: quizzes, isQuiz: true),
            if (incorrect.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _SectionTitle('Incorrect Quiz Answers'),
              _Panel(
                child: Column(
                  children: incorrect.map((raw) {
                    final item = Map<String, dynamic>.from(raw);
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: const Color(0xFFFFF5F5),
                          borderRadius: BorderRadius.circular(12)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item['quiz_title']?.toString() ?? 'Quiz',
                                style: const TextStyle(
                                    color: _muted, fontSize: 11)),
                            const SizedBox(height: 4),
                            Text(item['question_text']?.toString() ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Text(
                                'Student: ${item['selected_answer']}  •  Correct: ${item['correct_answer']}',
                                style:
                                    const TextStyle(color: Color(0xFF8E3B46))),
                          ]),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }
}

class _HistoryPanel extends StatelessWidget {
  final List<Map> items;
  final bool isQuiz;

  const _HistoryPanel({required this.items, required this.isQuiz});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: items.isEmpty
          ? const Text('No completed activity yet.',
              style: TextStyle(color: _muted))
          : Column(
              children: items.take(10).map((raw) {
                final item = Map<String, dynamic>.from(raw);
                final score = _integer(item['score']);
                final total = _integer(item['total_questions']);
                final result = total == 0 ? 0.0 : score / total * 100;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: result < 60
                        ? const Color(0xFFFFE4E7)
                        : const Color(0xFFDCEBED),
                    child: Icon(
                        isQuiz
                            ? Icons.assignment_outlined
                            : Icons.calculate_outlined,
                        color:
                            result < 60 ? const Color(0xFFB42335) : _primary),
                  ),
                  title: Text(
                      isQuiz
                          ? item['title']?.toString() ?? 'Quiz'
                          : '${item['subject']} • ${item['topic']}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(_dateLabel(
                      isQuiz ? item['submitted_at'] : item['completed_at'])),
                  trailing: Text('$score/$total\n${result.toStringAsFixed(1)}%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                );
              }).toList(),
            ),
    );
  }
}
