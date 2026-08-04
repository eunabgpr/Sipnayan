import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const Color progressBackground = Color(0xFFFBFAF5);
const Color progressSurface = Color(0xFFFFFFFF);
const Color progressBorder = Color(0xFFE6E0D5);

const Color progressPrimary = Color(0xFF245E68);
const Color progressSecondary = Color(0xFFF2A11F);
const Color progressRed = Color(0xFFB42335);

const Color progressText = Color(0xFF171717);
const Color progressMutedText = Color(0xFF6F6B68);
const Color progressSoftBackground = Color(0xFFF3EFE7);

class ProgressScreen extends StatefulWidget {
  final String token;

  const ProgressScreen({
    super.key,
    required this.token,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  int _totalExp = 0;
  int _currentLevel = 1;
  int _totalPracticeCompleted = 0;
  int _totalQuizzesCompleted = 0;

  List<_SubjectProgress> _subjects = [];

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  @override
  void initState() {
    super.initState();
    _fetchProgress();
  }

  Future<void> _fetchProgress() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/practice/progress'),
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
          message ?? 'Unable to load progress.',
        );
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception(
          'Invalid progress response.',
        );
      }

      final Map<String, dynamic> progressData;

      if (decodedBody['progress'] is Map) {
        progressData = Map<String, dynamic>.from(
          decodedBody['progress'] as Map,
        );
      } else {
        progressData = decodedBody;
      }

      final rawSubjects = decodedBody['subjects'] ?? progressData['subjects'];

      final subjects = _parseSubjects(rawSubjects);

      if (!mounted) return;

      setState(() {
        _totalExp = _toInt(
          progressData['total_exp'],
        );

        _currentLevel = _toInt(
          progressData['current_level'],
          defaultValue: 1,
        );

        _totalPracticeCompleted = _toInt(
          progressData['total_practice_completed'],
        );

        _totalQuizzesCompleted = _toInt(
          progressData['total_quizzes_completed'],
        );

        _subjects = subjects;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');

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

  List<_SubjectProgress> _parseSubjects(
    dynamic rawSubjects,
  ) {
    final defaultSubjects = <String, Color>{
      'Arithmetic': progressSecondary,
      'Math Literacy': progressPrimary,
      'Geometry': progressRed,
      'Algebra': const Color(0xFF7C3AED),
    };

    if (rawSubjects is! List) {
      return defaultSubjects.entries
          .map(
            (entry) => _SubjectProgress(
              name: entry.key,
              color: entry.value,
              completed: 0,
              total: 0,
              xp: 0,
            ),
          )
          .toList();
    }

    final parsedSubjects = <_SubjectProgress>[];

    for (final item in rawSubjects) {
      if (item is! Map) continue;

      final subjectData = Map<String, dynamic>.from(item);

      final name = subjectData['subject']?.toString() ??
          subjectData['name']?.toString() ??
          'Unknown';

      parsedSubjects.add(
        _SubjectProgress(
          name: name,
          color: defaultSubjects[name] ?? progressPrimary,
          completed: _toInt(
            subjectData['completed'] ??
                subjectData['correct_answers'] ??
                subjectData['correct'],
          ),
          total: _toInt(
            subjectData['total'] ?? subjectData['total_questions'],
          ),
          xp: _toInt(
            subjectData['xp'] ?? subjectData['exp_earned'],
          ),
        ),
      );
    }

    for (final entry in defaultSubjects.entries) {
      final exists = parsedSubjects.any(
        (subject) => subject.name == entry.key,
      );

      if (!exists) {
        parsedSubjects.add(
          _SubjectProgress(
            name: entry.key,
            color: entry.value,
            completed: 0,
            total: 0,
            xp: 0,
          ),
        );
      }
    }

    return parsedSubjects;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: progressBackground,
      body: Stack(
        children: [
          const _BackgroundGlow(),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _fetchProgress,
              color: progressPrimary,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      12,
                      18,
                      20,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 520,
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
        ],
      ),
    );
  }

  Widget _buildContent() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Your Progress',
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: progressText,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh progress',
              onPressed: _isLoading ? null : _fetchProgress,
              icon: const Icon(
                Icons.refresh_rounded,
                color: progressPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (_isLoading)
          const _LoadingState()
        else if (_errorMessage != null)
          _ErrorState(
            message: _errorMessage!,
            onRetry: _fetchProgress,
          )
        else ...[
          _buildOverallPerformanceCard(),
          const SizedBox(height: 16),
          _buildLevelProgressCard(),
          const SizedBox(height: 22),
          Text(
            'By Subject',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: progressText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your recorded performance for each subject.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: progressMutedText,
            ),
          ),
          const SizedBox(height: 12),
          for (final subject in _subjects) ...[
            _SubjectProgressCard(
              subject: subject,
            ),
            const SizedBox(height: 12),
          ],
        ],
        const SizedBox(height: 56),
      ],
    );
  }

  Widget _buildOverallPerformanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: progressSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: progressBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Overall Performance',
            style: TextStyle(
              color: progressText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _PerformanceMetric(
                  value: '$_totalExp',
                  label: 'Total XP',
                  color: progressPrimary,
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _PerformanceMetric(
                  value: '$_currentLevel',
                  label: 'Level',
                  color: progressSecondary,
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _PerformanceMetric(
                  value: '$_totalPracticeCompleted',
                  label: 'Practices',
                  color: progressRed,
                ),
              ),
            ],
          ),
          if (_totalQuizzesCompleted > 0) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.quiz_outlined,
                  color: progressPrimary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  '$_totalQuizzesCompleted quizzes completed',
                  style: const TextStyle(
                    color: progressMutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLevelProgressCard() {
    const xpPerLevel = 100;

    final xpWithinLevel = _totalExp % xpPerLevel;

    final levelProgress = xpWithinLevel / xpPerLevel;

    final remainingXp = xpPerLevel - xpWithinLevel;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: progressSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: progressBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: progressSoftBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: progressPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Level $_currentLevel',
                  style: const TextStyle(
                    color: progressText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$xpWithinLevel/$xpPerLevel XP',
                style: const TextStyle(
                  color: progressPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: levelProgress,
              minHeight: 9,
              backgroundColor: progressSoftBackground,
              valueColor: const AlwaysStoppedAnimation<Color>(
                progressPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$remainingXp XP needed for the next level',
            style: const TextStyle(
              color: progressMutedText,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectProgress {
  const _SubjectProgress({
    required this.name,
    required this.color,
    required this.completed,
    required this.total,
    required this.xp,
  });

  final String name;
  final Color color;
  final int completed;
  final int total;
  final int xp;
}

class _SubjectProgressCard extends StatelessWidget {
  const _SubjectProgressCard({
    required this.subject,
  });

  final _SubjectProgress subject;

  @override
  Widget build(BuildContext context) {
    final progress = subject.total == 0
        ? 0.0
        : (subject.completed / subject.total).clamp(0.0, 1.0);

    final hasData = subject.total > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: progressSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: progressBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: subject.color,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subject.name,
                  style: const TextStyle(
                    color: progressText,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                hasData ? '${(progress * 100).toStringAsFixed(0)}%' : 'No data',
                style: TextStyle(
                  color: hasData ? subject.color : progressMutedText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: progressSoftBackground,
              valueColor: AlwaysStoppedAnimation<Color>(
                subject.color,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: subject.color,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  hasData
                      ? '${subject.completed}/${subject.total} correct'
                      : 'No completed questions yet',
                  style: const TextStyle(
                    color: progressMutedText,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.star_border_rounded,
                size: 16,
                color: subject.color,
              ),
              const SizedBox(width: 4),
              Text(
                '${subject.xp} XP',
                style: const TextStyle(
                  color: progressMutedText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PerformanceMetric extends StatelessWidget {
  const _PerformanceMetric({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: progressMutedText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 46,
      margin: const EdgeInsets.symmetric(
        horizontal: 8,
      ),
      color: progressBorder,
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 320,
      child: Center(
        child: CircularProgressIndicator(
          color: progressPrimary,
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: progressSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF0CDD2),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 46,
            color: progressRed,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load progress',
            style: TextStyle(
              color: progressText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: progressMutedText,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: progressPrimary,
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

class _BackgroundGlow extends StatelessWidget {
  const _BackgroundGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -70,
            left: -60,
            child: _GlowBlob(
              color: progressPrimary.withOpacity(
                0.10,
              ),
              size: 180,
            ),
          ),
          Positioned(
            top: 150,
            right: -90,
            child: _GlowBlob(
              color: progressSecondary.withOpacity(
                0.08,
              ),
              size: 220,
            ),
          ),
          Positioned(
            bottom: 180,
            left: 10,
            child: _GlowBlob(
              color: progressRed.withOpacity(
                0.06,
              ),
              size: 160,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({
    required this.color,
    required this.size,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}
