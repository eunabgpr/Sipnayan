import 'package:flutter/material.dart';

import 'learn/algebra.dart';
import 'learn/arithmetic.dart';
import 'learn/geometry.dart';
import 'learn/math_literacy.dart';

class LearnScreen extends StatefulWidget {
  final int studentId;
  final String token;

  const LearnScreen({
    super.key,
    required this.studentId,
    required this.token,
  });

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFBFAF5),
      body: SafeArea(
        child: CustomScrollView(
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
                    constraints: const BoxConstraints(
                      maxWidth: 520,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Choose a Subject',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1F1F1F),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'What do you want to practice today?',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _SubjectCard(
                          title: 'Arithmetic',
                          description: 'Master numbers and operations',
                          icon: Icons.calculate_rounded,
                          topicsCount: 5,
                          solvedCount: 0,
                          backgroundColor: const Color(0xFFE7A53A),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ArithmeticScreen(
                                  studentId: widget.studentId,
                                  token: widget.token,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        _SubjectCard(
                          title: 'Math Literacy',
                          description: 'Apply math to real-life situations',
                          icon: Icons.bar_chart_rounded,
                          topicsCount: 5,
                          solvedCount: 0,
                          backgroundColor: const Color(0xFF376A75),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MathLiteracyScreen(
                                  studentId: widget.studentId,
                                  token: widget.token,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        _SubjectCard(
                          title: 'Geometry',
                          description: 'Explore shapes and space',
                          icon: Icons.change_history_rounded,
                          topicsCount: 6,
                          solvedCount: 0,
                          backgroundColor: const Color(0xFFB12B30),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => GeometryScreen(
                                  studentId: widget.studentId,
                                  token: widget.token,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        _SubjectCard(
                          title: 'Algebra',
                          description: 'Solve equations and functions',
                          icon: Icons.code_rounded,
                          topicsCount: 5,
                          solvedCount: 0,
                          backgroundColor: const Color(0xFF735A91),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AlgebraScreen(
                                  studentId: widget.studentId,
                                  token: widget.token,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.topicsCount,
    required this.solvedCount,
    required this.backgroundColor,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final int topicsCount;
  final int solvedCount;
  final Color backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.menu_book_rounded,
                    color: Colors.white.withOpacity(0.9),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$topicsCount topics',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.check_circle_outline_rounded,
                    color: Colors.white.withOpacity(0.9),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$solvedCount solved',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w500,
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
