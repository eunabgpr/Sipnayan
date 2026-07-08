import 'package:flutter/material.dart';

import 'dashboard.dart';
import 'learn.dart';

class QuizzesScreen extends StatefulWidget {
  const QuizzesScreen({super.key});

  @override
  State<QuizzesScreen> createState() => _QuizzesScreenState();
}

class _QuizzesScreenState extends State<QuizzesScreen> {
  int selectedIndex = 2;

  final List<_QuizCardData> quizzes = const [
    _QuizCardData(
      title: 'Number Crunch',
      subject: 'Arithmetic',
      difficulty: 'Easy',
      description:
          'Test your arithmetic skills with mixed operations and fractions.',
      questions: '5 questions',
      xp: '+125 XP',
      accentColor: Color(0xFFFFA000),
      icon: Icons.calculate_rounded,
    ),
    _QuizCardData(
      title: 'Shape Master',
      subject: 'Geometry',
      difficulty: 'Medium',
      description: 'Prove your geometry knowledge — angles, areas, and more.',
      questions: '5 questions',
      xp: '+150 XP',
      accentColor: Color(0xFF5B7CFA),
      icon: Icons.change_history_rounded,
    ),
    _QuizCardData(
      title: 'Equation Solver',
      subject: 'Algebra',
      difficulty: 'Medium',
      description:
          'Solve for x — algebraic expressions, equations, and functions.',
      questions: '5 questions',
      xp: '+150 XP',
      accentColor: Color(0xFFE055B8),
      icon: Icons.code_rounded,
    ),
    _QuizCardData(
      title: 'Real World Math',
      subject: 'Math Literacy',
      difficulty: 'Hard',
      description: 'Apply math to money, graphs, and everyday situations.',
      questions: '5 questions',
      xp: '+175 XP',
      accentColor: Color(0xFF10B981),
      icon: Icons.language_rounded,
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
                          'Quizzes',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1F1F1F),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'No hints. No retries. Higher rewards.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1E8FF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFD9C9FF)),
                          ),
                          child: Wrap(
                            spacing: 18,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: const [
                              _QuizBadge(
                                  icon: Icons.flash_on_rounded,
                                  label: '2.5× more XP',
                                  color: Color(0xFFF59E0B)),
                              _QuizBadge(
                                  icon: Icons.visibility_off_rounded,
                                  label: 'No hints',
                                  color: Color(0xFFEF4444)),
                              _QuizBadge(
                                  icon: Icons.cancel_rounded,
                                  label: 'No retries',
                                  color: Color(0xFFEF4444)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        for (final quiz in quizzes) ...[
                          _QuizCard(data: quiz),
                          const SizedBox(height: 14),
                        ],
                        const SizedBox(height: 96),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _BottomNav(
        selectedIndex: selectedIndex,
        onChanged: (value) {
          if (value == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const DashboardScreen()),
            );
          } else if (value == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LearnScreen()),
            );
          } else {
            setState(() => selectedIndex = value);
          }
        },
      ),
    );
  }
}

class _QuizCardData {
  const _QuizCardData({
    required this.title,
    required this.subject,
    required this.difficulty,
    required this.description,
    required this.questions,
    required this.xp,
    required this.accentColor,
    required this.icon,
  });

  final String title;
  final String subject;
  final String difficulty;
  final String description;
  final String questions;
  final String xp;
  final Color accentColor;
  final IconData icon;
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.data});

  final _QuizCardData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6DAFF)),
        boxShadow: [
          BoxShadow(
            color: data.accentColor.withOpacity(0.15),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 10,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      data.accentColor.withOpacity(0.95),
                      data.accentColor.withOpacity(0.55)
                    ],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  data.accentColor.withOpacity(0.95),
                                  data.accentColor.withOpacity(0.75)
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child:
                                Icon(data.icon, color: Colors.white, size: 26),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.title,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1F1F1F),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _Pill(
                                        label: data.subject,
                                        color: data.accentColor),
                                    _Pill(
                                        label: data.difficulty,
                                        color:
                                            _difficultyColor(data.difficulty)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.chevron_right_rounded,
                              color: data.accentColor, size: 30),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        data.description,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: const Color(0xFF6B4FA3),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Icon(Icons.help_outline_rounded,
                              size: 16, color: data.accentColor),
                          const SizedBox(width: 4),
                          Text(
                            data.questions,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF1D8),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '⚡ ${data.xp}',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: const Color(0xFFF59E0B),
                                fontWeight: FontWeight.w800,
                              ),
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
    );
  }

  Color _difficultyColor(String difficulty) {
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

class _QuizBadge extends StatelessWidget {
  const _QuizBadge(
      {required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF1F1F1F),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.selectedIndex, required this.onChanged});

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                selected: selectedIndex == 0,
                selectedColor: colorScheme.primary,
                onTap: () => onChanged(0),
              ),
              _NavItem(
                icon: Icons.menu_book_rounded,
                label: 'Learn',
                selected: selectedIndex == 1,
                selectedColor: colorScheme.primary,
                onTap: () => onChanged(1),
              ),
              _NavItem(
                icon: Icons.quiz_rounded,
                label: 'Quizzes',
                selected: selectedIndex == 2,
                selectedColor: colorScheme.primary,
                onTap: () => onChanged(2),
              ),
              _NavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Progress',
                selected: selectedIndex == 3,
                selectedColor: colorScheme.primary,
                onTap: () => onChanged(3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                selected: selectedIndex == 4,
                selectedColor: colorScheme.primary,
                onTap: () => onChanged(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected ? selectedColor : const Color(0xFF9CA3AF);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
