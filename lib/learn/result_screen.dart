import 'package:flutter/material.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.score,
    required this.totalQuestions,
    required this.xpEarned,
    required this.subject,
    required this.topic,
    required this.difficulty,
    this.isPending = false,
    this.requiresOnlineLogin = false,
  });

  final int score;
  final int totalQuestions;
  final int xpEarned;
  final String subject;
  final String topic;
  final String difficulty;
  final bool isPending;
  final bool requiresOnlineLogin;

  @override
  Widget build(BuildContext context) {
    final accuracy =
        totalQuestions == 0 ? 0 : ((score / totalQuestions) * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    size: 90,
                    color: Colors.orange,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Practice Complete!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$subject • $topic • $difficulty',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _ResultItem(
                          label: 'Score',
                          value: '$score / $totalQuestions',
                          icon: Icons.check_circle_outline,
                        ),
                        const Divider(height: 32),
                        _ResultItem(
                          label: 'Accuracy',
                          value: '$accuracy%',
                          icon: Icons.percent_rounded,
                        ),
                        const Divider(height: 32),
                        _ResultItem(
                          label: isPending ? 'XP Pending' : 'XP Earned',
                          value: '+$xpEarned XP',
                          icon: Icons.bolt_rounded,
                        ),
                      ],
                    ),
                  ),
                  if (isPending) ...[
                    const SizedBox(height: 16),
                    Text(
                      requiresOnlineLogin
                          ? 'Sign in online to sync this saved attempt.'
                          : 'Saved offline, waiting to sync',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF245E68),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF8540),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Continue',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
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
}

class _ResultItem extends StatelessWidget {
  const _ResultItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFFFF8540),
          size: 30,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
