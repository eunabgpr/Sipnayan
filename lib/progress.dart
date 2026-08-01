import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
      return 'http://localhost:3000';
    }

    // Android emulator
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

        throw Exception(message ?? 'Unable to load progress.');
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception('Invalid progress response.');
      }

      /*
       * This allows the screen to work with either:
       *
       * {
       *   "current_level": 1,
       *   "total_exp": 20,
       *   "total_practice_completed": 2
       * }
       *
       * or:
       *
       * {
       *   "progress": {
       *     "current_level": 1,
       *     "total_exp": 20
       *   }
       * }
       */

      final Map<String, dynamic> progressData;

      if (decodedBody['progress'] is Map<String, dynamic>) {
        progressData =
            Map<String, dynamic>.from(decodedBody['progress'] as Map);
      } else {
        progressData = decodedBody;
      }

      final rawSubjects = decodedBody['subjects'] ?? progressData['subjects'];

      final subjects = _parseSubjects(rawSubjects);

      if (!mounted) return;

      setState(() {
        _totalExp = _toInt(progressData['total_exp']);
        _currentLevel = _toInt(
          progressData['current_level'],
          defaultValue: 1,
        );
        _totalPracticeCompleted =
            _toInt(progressData['total_practice_completed']);
        _totalQuizzesCompleted =
            _toInt(progressData['total_quizzes_completed']);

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

    return int.tryParse(value?.toString() ?? '') ?? defaultValue;
  }

  List<_SubjectProgress> _parseSubjects(dynamic rawSubjects) {
    final defaultSubjects = <String, Color>{
      'Arithmetic': const Color(0xFFF59E0B),
      'Math Literacy': const Color(0xFF10B981),
      'Geometry': const Color(0xFF3B82F6),
      'Algebra': const Color(0xFFEC4899),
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
          color: defaultSubjects[name] ?? const Color(0xFF7C3AED),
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
      backgroundColor: const Color(0xFFF8F5FF),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchProgress,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  24,
                  20,
                  20,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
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
                  color: const Color(0xFF111827),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh progress',
              onPressed: _isLoading ? null : _fetchProgress,
              icon: const Icon(Icons.refresh_rounded),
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
          _buildOverallPerformanceCard(theme),
          const SizedBox(height: 22),
          _buildLevelProgressCard(theme),
          const SizedBox(height: 22),
          Text(
            'By Subject',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your recorded performance for each subject.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 12),
          for (final subject in _subjects) ...[
            _SubjectProgressCard(subject: subject),
            const SizedBox(height: 14),
          ],
        ],
        const SizedBox(height: 56),
      ],
    );
  }

  Widget _buildOverallPerformanceCard(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF7C3AED),
            Color(0xFF6D28D9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6D28D9).withOpacity(0.24),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Overall Performance',
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.white.withOpacity(0.92),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _PerformanceMetric(
                  value: '$_totalExp',
                  label: 'Total XP',
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _PerformanceMetric(
                  value: '$_currentLevel',
                  label: 'Current Level',
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _PerformanceMetric(
                  value: '$_totalPracticeCompleted',
                  label: 'Practices',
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
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  '$_totalQuizzesCompleted quizzes completed',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.85),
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

  Widget _buildLevelProgressCard(ThemeData theme) {
    const xpPerLevel = 100;

    final xpWithinLevel = _totalExp % xpPerLevel;
    final levelProgress = xpWithinLevel / xpPerLevel;
    final remainingXp = xpPerLevel - xpWithinLevel;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE4D9FF),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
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
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Color(0xFF7C3AED),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Level $_currentLevel',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: const Color(0xFF111827),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$xpWithinLevel/$xpPerLevel XP',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF7C3AED),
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
              minHeight: 10,
              backgroundColor: const Color(0xFFEDE7FF),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF7C3AED),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$remainingXp XP needed for the next level',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF6B7280),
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
    final theme = Theme.of(context);

    final progress = subject.total == 0
        ? 0.0
        : (subject.completed / subject.total).clamp(0.0, 1.0);

    final hasData = subject.total > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE4D9FF),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 12,
                color: subject.color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subject.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                  ),
                ),
              ),
              Text(
                hasData ? '${(progress * 100).toStringAsFixed(0)}%' : 'No data',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: hasData ? subject.color : const Color(0xFF9CA3AF),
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
              backgroundColor: const Color(0xFFEDE7FF),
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
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  hasData
                      ? '${subject.completed}/${subject.total} correct'
                      : 'No completed questions yet',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF6B7280),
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
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF6B7280),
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
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.8),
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
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withOpacity(0.18),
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
          color: Color(0xFF7C3AED),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFCA5A5),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 46,
            color: Color(0xFFDC2626),
          ),
          const SizedBox(height: 12),
          Text(
            'Unable to load progress',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF6B7280),
                ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
