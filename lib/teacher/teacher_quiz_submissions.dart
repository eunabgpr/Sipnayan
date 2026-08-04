import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const Color submissionBackground = Color(0xFFFBFAF5);
const Color submissionSurface = Color(0xFFFFFFFF);
const Color submissionBorder = Color(0xFFE6E0D5);

const Color submissionPrimary = Color(0xFF245E68);
const Color submissionSecondary = Color(0xFFF2A11F);
const Color submissionRed = Color(0xFFB42335);
const Color submissionGreen = Color(0xFF2D8B72);

const Color submissionText = Color(0xFF171717);
const Color submissionMuted = Color(0xFF6F6B68);
const Color submissionSoft = Color(0xFFF3EFE7);

class TeacherQuizSubmissionsScreen extends StatefulWidget {
  const TeacherQuizSubmissionsScreen({
    super.key,
    required this.token,
    required this.quizId,
    required this.quizTitle,
  });

  final String token;
  final int quizId;
  final String quizTitle;

  @override
  State<TeacherQuizSubmissionsScreen> createState() =>
      _TeacherQuizSubmissionsScreenState();
}

class _TeacherQuizSubmissionsScreenState
    extends State<TeacherQuizSubmissionsScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  List<_QuizSubmission> _submissions = [];

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  @override
  void initState() {
    super.initState();
    _fetchSubmissions();
  }

  Future<void> _fetchSubmissions() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final Uri uri = Uri.parse(
        '$baseUrl/api/teacher/quizzes/${widget.quizId}/submissions',
      );

      debugPrint('QUIZ SUBMISSIONS URL: $uri');

      final http.Response response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      ).timeout(
        const Duration(seconds: 30),
      );

      debugPrint(
        'QUIZ SUBMISSIONS STATUS: ${response.statusCode}',
      );

      debugPrint(
        'QUIZ SUBMISSIONS BODY: ${response.body}',
      );

      final dynamic decoded = jsonDecode(
        response.body,
      );

      if (response.statusCode != 200) {
        String message = 'Unable to load student submissions.';

        if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
        }

        throw Exception(message);
      }

      if (decoded is! Map) {
        throw Exception(
          'Invalid server response.',
        );
      }

      final dynamic rawSubmissions = decoded['submissions'];

      if (rawSubmissions is! List) {
        throw Exception(
          'Submission list was not found.',
        );
      }

      final List<_QuizSubmission> loaded = rawSubmissions.map<_QuizSubmission>(
        (dynamic item) {
          if (item is! Map) {
            throw Exception(
              'A submission has an invalid format.',
            );
          }

          final Map<String, dynamic> data = Map<String, dynamic>.from(item);

          return _QuizSubmission(
            attemptId: _toInt(
              data['attempt_id'],
            ),
            quizId: _toInt(
              data['quiz_id'],
            ),
            studentId: _toInt(
              data['student_id'],
            ),
            studentName:
                data['student_name']?.toString().trim().isNotEmpty == true
                    ? data['student_name'].toString().trim()
                    : 'Unnamed Student',
            status:
                data['status']?.toString().trim().toLowerCase() ?? 'submitted',
            score: _toInt(
              data['score'],
            ),
            totalQuestions: _toInt(
              data['total_questions'],
            ),
            submittedAt: data['submitted_at']?.toString(),
            returnedAt: data['returned_at']?.toString(),
            teacherFeedback: data['teacher_feedback']?.toString(),
          );
        },
      ).toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _submissions = loaded;
        _isLoading = false;
        _errorMessage = null;
      });
    } on TimeoutException {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage =
            'The request timed out. Make sure the backend is running.';
      });
    } on FormatException {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage = 'The server returned an invalid response.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString().replaceFirst(
              'Exception: ',
              '',
            );
      });
    }
  }

  static int _toInt(
    dynamic value, {
    int defaultValue = 0,
  }) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        defaultValue;
  }

  String _formatDate(
    String? rawDate,
  ) {
    if (rawDate == null || rawDate.trim().isEmpty) {
      return 'Date unavailable';
    }

    try {
      final DateTime parsed = DateTime.parse(rawDate).toLocal();

      final String month = _monthName(parsed.month);

      final String hour = parsed.hour == 0
          ? '12'
          : parsed.hour > 12
              ? '${parsed.hour - 12}'
              : '${parsed.hour}';

      final String minute = parsed.minute.toString().padLeft(2, '0');

      final String period = parsed.hour >= 12 ? 'PM' : 'AM';

      return '$month ${parsed.day}, ${parsed.year} • $hour:$minute $period';
    } catch (_) {
      return rawDate;
    }
  }

  String _monthName(int month) {
    const List<String> months = [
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

    if (month < 1 || month > 12) {
      return '';
    }

    return months[month - 1];
  }

  int get _submittedCount {
    return _submissions
        .where(
          (submission) => submission.status == 'submitted',
        )
        .length;
  }

  int get _returnedCount {
    return _submissions
        .where(
          (submission) => submission.status == 'returned',
        )
        .length;
  }

  void _openSubmission(
    _QuizSubmission submission,
  ) {
    if (submission.attemptId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This submission does not have a valid attempt ID.',
          ),
        ),
      );

      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          submission.status == 'returned'
              ? 'Returned quiz review screen will open next.'
              : 'Teacher grading screen will open next.',
        ),
      ),
    );

    // Replace the temporary SnackBar with navigation later:
    //
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(
    //     builder: (_) => TeacherQuizReviewScreen(
    //       token: widget.token,
    //       quizId: widget.quizId,
    //       attemptId: submission.attemptId,
    //       quizTitle: widget.quizTitle,
    //       studentName: submission.studentName,
    //     ),
    //   ),
    // );
  }

  Widget _buildLoading() {
    return const SizedBox(
      height: 500,
      child: Center(
        child: CircularProgressIndicator(
          color: submissionPrimary,
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: submissionSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF0CDD2),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9E7),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: submissionRed,
              size: 38,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Unable to load submissions',
            style: TextStyle(
              color: submissionText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage ?? 'Failed to load student submissions.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: submissionMuted,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _fetchSubmissions,
            style: FilledButton.styleFrom(
              backgroundColor: submissionPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
            ),
            icon: const Icon(
              Icons.refresh_rounded,
            ),
            label: const Text(
              'Try Again',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: submissionSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: submissionBorder,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.assignment_turned_in_outlined,
            size: 54,
            color: submissionMuted,
          ),
          SizedBox(height: 14),
          Text(
            'No submissions yet',
            style: TextStyle(
              color: submissionText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Students who submit this quiz will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: submissionMuted,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: submissionPrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryItem(
              value: '${_submissions.length}',
              label: 'Total',
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryItem(
              value: '$_submittedCount',
              label: 'For Review',
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryItem(
              value: '$_returnedCount',
              label: 'Returned',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: submissionBackground,
      appBar: AppBar(
        backgroundColor: submissionBackground,
        surfaceTintColor: submissionBackground,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.quizTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: submissionText,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Text(
              'Student Submissions',
              style: TextStyle(
                color: submissionMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh submissions',
            onPressed: _isLoading ? null : _fetchSubmissions,
            icon: const Icon(
              Icons.refresh_rounded,
              color: submissionPrimary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: submissionPrimary,
          onRefresh: _fetchSubmissions,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  14,
                  18,
                  90,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 720,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isLoading)
                            _buildLoading()
                          else if (_errorMessage != null)
                            _buildError()
                          else ...[
                            _buildSummary(),
                            const SizedBox(
                              height: 18,
                            ),
                            Text(
                              '${_submissions.length} submission${_submissions.length == 1 ? '' : 's'}',
                              style: const TextStyle(
                                color: submissionText,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            if (_submissions.isEmpty)
                              _buildEmpty()
                            else
                              for (final submission in _submissions) ...[
                                _SubmissionCard(
                                  submission: submission,
                                  submittedDate: _formatDate(
                                    submission.submittedAt,
                                  ),
                                  returnedDate: _formatDate(
                                    submission.returnedAt,
                                  ),
                                  onTap: () {
                                    _openSubmission(
                                      submission,
                                    );
                                  },
                                ),
                                const SizedBox(
                                  height: 12,
                                ),
                              ],
                          ],
                        ],
                      ),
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
}

class _QuizSubmission {
  const _QuizSubmission({
    required this.attemptId,
    required this.quizId,
    required this.studentId,
    required this.studentName,
    required this.status,
    required this.score,
    required this.totalQuestions,
    required this.submittedAt,
    required this.returnedAt,
    required this.teacherFeedback,
  });

  final int attemptId;
  final int quizId;
  final int studentId;
  final String studentName;
  final String status;
  final int score;
  final int totalQuestions;
  final String? submittedAt;
  final String? returnedAt;
  final String? teacherFeedback;

  bool get isReturned {
    return status == 'returned';
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({
    required this.submission,
    required this.submittedDate,
    required this.returnedDate,
    required this.onTap,
  });

  final _QuizSubmission submission;
  final String submittedDate;
  final String returnedDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color statusColor =
        submission.isReturned ? submissionGreen : submissionSecondary;

    final Color statusBackground = submission.isReturned
        ? const Color(0xFFE8F3F1)
        : const Color(0xFFFFF2D9);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: submissionSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: submissionBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.035),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: submissionSoft,
                  borderRadius: BorderRadius.circular(
                    15,
                  ),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: submissionPrimary,
                  size: 27,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            submission.studentName,
                            style: const TextStyle(
                              color: submissionText,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusBackground,
                            borderRadius: BorderRadius.circular(
                              999,
                            ),
                          ),
                          child: Text(
                            submission.isReturned ? 'Returned' : 'For Review',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: submissionMuted,
                        ),
                        const SizedBox(
                          width: 5,
                        ),
                        Expanded(
                          child: Text(
                            submission.isReturned
                                ? 'Returned $returnedDate'
                                : 'Submitted $submittedDate',
                            style: const TextStyle(
                              color: submissionMuted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        _SubmissionInfo(
                          icon: Icons.help_outline_rounded,
                          text:
                              '${submission.totalQuestions} question${submission.totalQuestions == 1 ? '' : 's'}',
                        ),
                        if (submission.isReturned)
                          _SubmissionInfo(
                            icon: Icons.score_outlined,
                            text:
                                '${submission.score}/${submission.totalQuestions}',
                            color: submissionGreen,
                          ),
                      ],
                    ),
                    if (submission.teacherFeedback?.trim().isNotEmpty ==
                        true) ...[
                      const SizedBox(
                        height: 12,
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: submissionSoft,
                          borderRadius: BorderRadius.circular(
                            12,
                          ),
                        ),
                        child: Text(
                          submission.teacherFeedback!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: submissionMuted,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                submission.isReturned
                    ? Icons.visibility_outlined
                    : Icons.rate_review_outlined,
                color: statusColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubmissionInfo extends StatelessWidget {
  const _SubmissionInfo({
    required this.icon,
    required this.text,
    this.color = submissionMuted,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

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
            color: Colors.white.withOpacity(0.82),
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
      color: Colors.white.withOpacity(0.18),
    );
  }
}
