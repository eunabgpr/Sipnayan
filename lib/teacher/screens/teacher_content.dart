import 'package:flutter/material.dart';

import '../questions/question_list_screen.dart';
import '../reviewer/teacher_reviewer_list_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Color(0xFFFFFFFF);
const Color _primary = Color(0xFF245E68);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);

class TeacherContent extends StatelessWidget {
  const TeacherContent({
    super.key,
    required this.token,
    this.classId,
  });

  final String token;
  final int? classId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 110),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Learning Content',
                    style: TextStyle(
                      color: _text,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Manage practice questions and topic reviewers for your students.',
                    style: TextStyle(color: _muted, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  _ContentCard(
                    icon: Icons.quiz_outlined,
                    title: 'Practice Questions',
                    description:
                        'Create, edit, and manage questions used during practice.',
                    color: const Color(0xFF245E68),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuestionListScreen(
                            token: token,
                            classId: classId,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  _ContentCard(
                    icon: Icons.auto_stories_outlined,
                    title: 'Review Notes',
                    description:
                        'Add topic reviewers, lesson notes, examples, and images.',
                    color: const Color(0xFFF57C32),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TeacherReviewerListScreen(
                            token: token,
                            initialClassId: classId,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.11),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.chevron_right_rounded, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}
