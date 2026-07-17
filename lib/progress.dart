import 'package:flutter/material.dart';

// No direct imports required; page is displayed inside NavigationPage
// bottom nav centralized in navigation.dart

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int selectedIndex = 3;

  final List<_SubjectProgress> subjects = const [
    _SubjectProgress(
      name: 'Arithmetic',
      color: Color(0xFFF59E0B),
      completed: 0,
      total: 0,
      xp: 0,
    ),
    _SubjectProgress(
      name: 'Math Literacy',
      color: Color(0xFF10B981),
      completed: 0,
      total: 0,
      xp: 0,
    ),
    _SubjectProgress(
      name: 'Geometry',
      color: Color(0xFF3B82F6),
      completed: 0,
      total: 0,
      xp: 0,
    ),
    _SubjectProgress(
      name: 'Algebra',
      color: Color(0xFFEC4899),
      completed: 0,
      total: 0,
      xp: 0,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Progress',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    const Color(0xFF6D28D9).withOpacity(0.24),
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
                                children: const [
                                  Expanded(
                                    child: _PerformanceMetric(
                                      value: '0',
                                      label: 'Total Questions',
                                    ),
                                  ),
                                  _VerticalDivider(),
                                  Expanded(
                                    child: _PerformanceMetric(
                                      value: '0',
                                      label: 'Correct',
                                    ),
                                  ),
                                  _VerticalDivider(),
                                  Expanded(
                                    child: _PerformanceMetric(
                                      value: '0%',
                                      label: 'Accuracy',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'By Subject',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final subject in subjects) ...[
                          _SubjectProgressCard(subject: subject),
                          const SizedBox(height: 14),
                        ],
                        const SizedBox(height: 56),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      // Bottom navigation handled by NavigationPage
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
  const _SubjectProgressCard({required this.subject});

  final _SubjectProgress subject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress =
        subject.total == 0 ? 0.0 : subject.completed / subject.total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4D9FF)),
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
              Icon(Icons.circle, size: 12, color: subject.color),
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
                '${(progress * 100).toStringAsFixed(0)}%',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: subject.color,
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
              valueColor: AlwaysStoppedAnimation<Color>(subject.color),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.check_circle_outline_rounded,
                  size: 16, color: subject.color),
              const SizedBox(width: 4),
              Text(
                '${subject.completed}/${subject.total} correct',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(width: 14),
              Icon(Icons.star_border_rounded, size: 16, color: subject.color),
              const SizedBox(width: 4),
              Text(
                '${subject.xp} XP earned',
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
  const _PerformanceMetric({required this.value, required this.label});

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
