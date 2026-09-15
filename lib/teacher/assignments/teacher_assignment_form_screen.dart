import 'package:flutter/material.dart';

import 'assignment_api.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _primary = Color(0xFF245E68);
const Color _border = Color(0xFFE6E0D5);
const Color _muted = Color(0xFF6F6B68);

class TeacherAssignmentSubmissionsScreen extends StatefulWidget {
  const TeacherAssignmentSubmissionsScreen({
    super.key,
    required this.token,
    required this.assignmentId,
  });

  final String token;
  final int assignmentId;

  @override
  State<TeacherAssignmentSubmissionsScreen> createState() =>
      _TeacherAssignmentSubmissionsScreenState();
}

class _TeacherAssignmentSubmissionsScreenState
    extends State<TeacherAssignmentSubmissionsScreen> {
  late final AssignmentApi _api;
  bool _loading = true;
  String? _error;
  String _title = 'Submissions';
  List<Map<String, dynamic>> _submissions = [];

  @override
  void initState() {
    super.initState();
    _api = AssignmentApi(widget.token);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getSubmissions(widget.assignmentId);
      final assignment = data['assignment'] as Map?;
      final submissions = (data['submissions'] as List<dynamic>? ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _title = assignment?['title']?.toString() ?? 'Submissions';
        _submissions = submissions;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: _background,
        title: const Text('Submissions'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 14),
                        FilledButton(
                            onPressed: _load, child: const Text('Try Again')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
                    children: [
                      Text(
                        _title,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${_submissions.length} attempt${_submissions.length == 1 ? '' : 's'}',
                        style: const TextStyle(color: _muted),
                      ),
                      const SizedBox(height: 18),
                      if (_submissions.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _border),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.inbox_outlined,
                                  size: 45, color: _muted),
                              SizedBox(height: 12),
                              Text(
                                'No student submissions yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _muted),
                              ),
                            ],
                          ),
                        )
                      else
                        ..._submissions.map((submission) {
                          final score = submission['score'];
                          final total = submission['total_points'];
                          final submitted = submission['status'] == 'Submitted';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _border),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _primary.withOpacity(.1),
                                  foregroundColor: _primary,
                                  child:
                                      const Icon(Icons.person_outline_rounded),
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        submission['full_name']?.toString() ??
                                            'Student',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${submission['student_number'] ?? ''}  •  Attempt ${submission['attempt_number'] ?? 1}',
                                        style: const TextStyle(
                                            color: _muted, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      submitted
                                          ? '$score / $total'
                                          : 'In progress',
                                      style: TextStyle(
                                        color: submitted
                                            ? _primary
                                            : const Color(0xFFF57C32),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      submission['status']?.toString() ?? '',
                                      style: const TextStyle(
                                          color: _muted, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}
