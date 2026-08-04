import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'student_quiz_questions.dart';

class QuizzesScreen extends StatefulWidget {
  const QuizzesScreen({
    super.key,
    required this.token,
  });

  final String token;

  @override
  State<QuizzesScreen> createState() => _QuizzesScreenState();
}

class _QuizzesScreenState extends State<QuizzesScreen> {
  static const Color backgroundColor = Color(0xFFFBFAF5);
  static const Color primaryTeal = Color(0xFF286772);
  static const Color primaryOrange = Color(0xFFFF8C42);
  static const Color darkText = Color(0xFF202024);
  static const Color mutedText = Color(0xFF6B7280);
  static const Color softBorder = Color(0xFFE8E1D6);

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  bool isLoading = true;
  String? errorMessage;

  List<_QuizCardData> quizzes = [];

  @override
  void initState() {
    super.initState();
    _fetchQuizzes();
  }

  Future<void> _fetchQuizzes() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final Uri uri = Uri.parse(
        '$baseUrl/api/quizzes',
      );

      debugPrint('QUIZZES URL: $uri');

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
        'QUIZZES STATUS: ${response.statusCode}',
      );

      debugPrint(
        'QUIZZES BODY: ${response.body}',
      );

      final dynamic decoded = jsonDecode(
        response.body,
      );

      if (response.statusCode != 200) {
        String message = 'Failed to retrieve quizzes.';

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

      final dynamic quizData = decoded['quizzes'];

      if (quizData is! List) {
        throw Exception(
          'Quiz list was not found.',
        );
      }

      final List<_QuizCardData> loadedQuizzes = quizData.map<_QuizCardData>(
        (dynamic item) {
          if (item is! Map) {
            throw Exception(
              'A quiz has an invalid format.',
            );
          }

          final Map<String, dynamic> data = Map<String, dynamic>.from(item);

          final int quizId = int.tryParse(
                data['quiz_id']?.toString() ?? '',
              ) ??
              0;

          final String topic =
              data['topic']?.toString().trim() ?? 'General Math';

          final String difficulty =
              data['difficulty']?.toString().trim() ?? 'Easy';

          final int totalQuestions = int.tryParse(
                data['total_questions']?.toString() ?? '0',
              ) ??
              0;

          final int? timeLimit = data['time_limit_minutes'] == null
              ? null
              : int.tryParse(
                  data['time_limit_minutes'].toString(),
                );

          final bool alreadyCompleted = _toBool(
            data['already_completed'],
          );

          final bool canTake = data['can_take'] == null
              ? true
              : _toBool(
                  data['can_take'],
                );

          final String title =
              data['title']?.toString().trim().isNotEmpty == true
                  ? data['title'].toString().trim()
                  : 'Untitled Quiz';

          final String description =
              data['description']?.toString().trim().isNotEmpty == true
                  ? data['description'].toString().trim()
                  : 'Complete this teacher-assigned quiz.';

          final String? teacherName =
              data['teacher_name']?.toString().trim().isNotEmpty == true
                  ? data['teacher_name'].toString().trim()
                  : null;

          return _QuizCardData(
            quizId: quizId,
            title: title,
            subject: _subjectFromTopic(topic),
            topic: topic,
            difficulty: difficulty,
            description: description,
            teacherName: teacherName,
            totalQuestions: totalQuestions,
            timeLimitMinutes: timeLimit,
            alreadyCompleted: alreadyCompleted,
            canTake: canTake,
            accentColor: _subjectColor(topic),
            icon: _subjectIcon(topic),
          );
        },
      ).toList();

      if (!mounted) {
        return;
      }

      setState(() {
        quizzes = loadedQuizzes;
        isLoading = false;
        errorMessage = null;
      });
    } on TimeoutException {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage =
            'The request timed out. Make sure the backend is running.';
      });
    } on FormatException {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = 'The server returned an invalid response.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = error.toString().replaceFirst(
              'Exception: ',
              '',
            );
      });
    }
  }

  static bool _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }

    if (value is num) {
      return value != 0;
    }

    final String normalized = value?.toString().trim().toLowerCase() ?? '';

    return normalized == 'true' || normalized == '1';
  }

  static String _subjectFromTopic(
    String topic,
  ) {
    const Set<String> arithmeticTopics = {
      'Basic Operations',
      'Fractions',
      'Decimals',
      'Ratios',
      'Percentages',
    };

    const Set<String> geometryTopics = {
      'Properties of Trapezoids and Kites',
      'Triangle Congruence, CPCTC, and Two-Column Proofs',
    };

    const Set<String> algebraTopics = {
      'Quadratic Functions',
      'Quadratic Functions — Modeling, Graphing, and Transformations',
      'Solving Quadratic Equations',
    };

    const Set<String> mathLiteracyTopics = {
      'Money and Finance',
      'Money & Finance',
      'Graphs and Charts',
      'Graphs & Charts',
      'Measurement',
      'Data Interpretation',
      'Time and Schedules',
      'Time & Schedules',
    };

    if (arithmeticTopics.contains(topic)) {
      return 'Arithmetic';
    }

    if (geometryTopics.contains(topic)) {
      return 'Geometry';
    }

    if (algebraTopics.contains(topic)) {
      return 'Algebra';
    }

    if (mathLiteracyTopics.contains(topic)) {
      return 'Math Literacy';
    }

    return 'Mathematics';
  }

  static Color _subjectColor(
    String topic,
  ) {
    final String subject = _subjectFromTopic(topic);

    switch (subject) {
      case 'Arithmetic':
        return primaryOrange;

      case 'Geometry':
        return primaryTeal;

      case 'Algebra':
        return const Color(0xFF6B4FA3);

      case 'Math Literacy':
        return const Color(0xFF2D8B72);

      default:
        return const Color(0xFF8B5CF6);
    }
  }

  static IconData _subjectIcon(
    String topic,
  ) {
    final String subject = _subjectFromTopic(topic);

    switch (subject) {
      case 'Arithmetic':
        return Icons.calculate_rounded;

      case 'Geometry':
        return Icons.change_history_rounded;

      case 'Algebra':
        return Icons.functions_rounded;

      case 'Math Literacy':
        return Icons.account_balance_wallet_rounded;

      default:
        return Icons.menu_book_rounded;
    }
  }

  void _openQuiz(
    _QuizCardData quiz,
  ) {
    if (!quiz.canTake) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You already completed this quiz and retries are disabled.',
          ),
        ),
      );

      return;
    }

    if (quiz.quizId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This quiz does not have a valid ID.',
          ),
        ),
      );

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentQuizQuestionsScreen(
          token: widget.token,
          quizId: quiz.quizId,
          title: quiz.title,
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(
        vertical: 80,
      ),
      child: Center(
        child: CircularProgressIndicator(
          color: primaryTeal,
        ),
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 60,
        horizontal: 20,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                color: Color(0xFFEF4444),
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Unable to load quizzes',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: darkText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ?? 'Failed to load quizzes.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: mutedText,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _fetchQuizzes,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryTeal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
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
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 70,
        horizontal: 24,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F3F1),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.quiz_outlined,
                size: 40,
                color: primaryTeal,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No quizzes available',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: darkText,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your teacher has not assigned an active quiz with questions to your class yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: mutedText,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _fetchQuizzes,
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryTeal,
                side: const BorderSide(
                  color: primaryTeal,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text(
                'Refresh',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: primaryTeal,
          onRefresh: _fetchQuizzes,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  24,
                  20,
                  90,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 620,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Quizzes',
                                      style: theme.textTheme.headlineLarge
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: darkText,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 5,
                                    ),
                                    Text(
                                      'Complete the quizzes assigned by your teacher.',
                                      style:
                                          theme.textTheme.bodyLarge?.copyWith(
                                        color: mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Refresh quizzes',
                                onPressed: isLoading ? null : _fetchQuizzes,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  color: primaryTeal,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(
                            height: 24,
                          ),
                          if (isLoading)
                            _buildLoading()
                          else if (errorMessage != null)
                            _buildError()
                          else if (quizzes.isEmpty)
                            _buildEmpty()
                          else ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFEAF5F4,
                                ),
                                borderRadius: BorderRadius.circular(
                                  16,
                                ),
                                border: Border.all(
                                  color: const Color(
                                    0xFFCFE4E1,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.school_rounded,
                                    color: primaryTeal,
                                  ),
                                  const SizedBox(
                                    width: 10,
                                  ),
                                  Expanded(
                                    child: Text(
                                      '${quizzes.length} teacher-assigned ${quizzes.length == 1 ? 'quiz' : 'quizzes'} available',
                                      style: const TextStyle(
                                        color: primaryTeal,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(
                              height: 16,
                            ),
                            for (final _QuizCardData quiz in quizzes) ...[
                              _QuizCard(
                                data: quiz,
                                onTap: () => _openQuiz(
                                  quiz,
                                ),
                              ),
                              const SizedBox(
                                height: 14,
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

class _QuizCardData {
  const _QuizCardData({
    required this.quizId,
    required this.title,
    required this.subject,
    required this.topic,
    required this.difficulty,
    required this.description,
    required this.teacherName,
    required this.totalQuestions,
    required this.timeLimitMinutes,
    required this.alreadyCompleted,
    required this.canTake,
    required this.accentColor,
    required this.icon,
  });

  final int quizId;
  final String title;
  final String subject;
  final String topic;
  final String difficulty;
  final String description;
  final String? teacherName;
  final int totalQuestions;
  final int? timeLimitMinutes;
  final bool alreadyCompleted;
  final bool canTake;
  final Color accentColor;
  final IconData icon;
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({
    required this.data,
    required this.onTap,
  });

  final _QuizCardData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Opacity(
      opacity: data.canTake ? 1 : 0.65,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _QuizzesScreenState.softBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.045),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Container(
                    width: 6,
                    decoration: BoxDecoration(
                      color: data.accentColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(
                          22,
                        ),
                        bottomLeft: Radius.circular(
                          22,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: data.accentColor.withOpacity(
                                    0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    15,
                                  ),
                                ),
                                child: Icon(
                                  data.icon,
                                  color: data.accentColor,
                                  size: 27,
                                ),
                              ),
                              const SizedBox(
                                width: 13,
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data.title,
                                      style:
                                          theme.textTheme.titleLarge?.copyWith(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: _QuizzesScreenState.darkText,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 7,
                                    ),
                                    Wrap(
                                      spacing: 7,
                                      runSpacing: 7,
                                      children: [
                                        _Pill(
                                          label: data.subject,
                                          color: data.accentColor,
                                        ),
                                        _Pill(
                                          label: data.difficulty,
                                          color: _difficultyColor(
                                            data.difficulty,
                                          ),
                                        ),
                                        if (data.alreadyCompleted)
                                          const _Pill(
                                            label: 'Completed',
                                            color: Color(
                                              0xFF10B981,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(
                                width: 8,
                              ),
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: data.accentColor.withOpacity(
                                    0.10,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  data.canTake
                                      ? Icons.arrow_forward_rounded
                                      : Icons.lock_rounded,
                                  color: data.accentColor,
                                  size: 21,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(
                            height: 15,
                          ),
                          Text(
                            data.topic,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: data.accentColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(
                            height: 6,
                          ),
                          Text(
                            data.description,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: _QuizzesScreenState.mutedText,
                              height: 1.4,
                            ),
                          ),
                          if (data.teacherName != null) ...[
                            const SizedBox(
                              height: 10,
                            ),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_outline_rounded,
                                  size: 17,
                                  color: _QuizzesScreenState.mutedText,
                                ),
                                const SizedBox(
                                  width: 5,
                                ),
                                Expanded(
                                  child: Text(
                                    'Assigned by ${data.teacherName}',
                                    style: const TextStyle(
                                      color: _QuizzesScreenState.mutedText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(
                            height: 15,
                          ),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _QuizInfo(
                                icon: Icons.help_outline_rounded,
                                label:
                                    '${data.totalQuestions} ${data.totalQuestions == 1 ? 'question' : 'questions'}',
                                color: data.accentColor,
                              ),
                              if (data.timeLimitMinutes != null)
                                _QuizInfo(
                                  icon: Icons.timer_outlined,
                                  label: '${data.timeLimitMinutes} min',
                                  color: _QuizzesScreenState.mutedText,
                                ),
                              _QuizInfo(
                                icon: data.canTake
                                    ? Icons.play_circle_outline_rounded
                                    : Icons.lock_outline_rounded,
                                label: data.canTake
                                    ? 'Ready to take'
                                    : 'Retake unavailable',
                                color: data.canTake
                                    ? _QuizzesScreenState.primaryTeal
                                    : const Color(
                                        0xFFEF4444,
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _difficultyColor(
    String difficulty,
  ) {
    switch (difficulty) {
      case 'Easy':
        return const Color(0xFF10B981);

      case 'Medium':
        return const Color(0xFFF59E0B);

      case 'Hard':
        return const Color(0xFFEF4444);

      default:
        return const Color(0xFF8B5CF6);
    }
  }
}

class _QuizInfo extends StatelessWidget {
  const _QuizInfo({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 17,
          color: color,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: _QuizzesScreenState.mutedText,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
