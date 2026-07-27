import 'package:flutter/material.dart';
import 'question_screen.dart';

class SubjectDetailScreen extends StatefulWidget {
  const SubjectDetailScreen({
    super.key,
    required this.subject,
    required this.topics,
    required this.gradientColors,
  });

  final String subject;
  final List<String> topics;
  final List<Color> gradientColors;

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  int selectedIndex = 1; // Learn tab
  String? selectedTopic;
  String selectedDifficulty = 'Easy';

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
                        // Title
                        Text(
                          widget.subject,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1F1F1F),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pick a topic and difficulty to start',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Breadcrumb
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Text(
                                'All Subjects',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: const Color(0xFFD97706),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.subject,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF1F1F1F),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Stats Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Column(
                            children: [
                              _StatRow(
                                label: 'Questions solved',
                                value: '0',
                                valueColor: const Color(0xFFD97706),
                              ),
                              const SizedBox(height: 12),
                              _StatRow(
                                label: 'Correct answers',
                                value: '0',
                                valueColor: const Color(0xFF22C55E),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Pick a Topic
                        Text(
                          'Pick a Topic',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1F1F1F),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: widget.topics.map((topic) {
                            final isSelected = selectedTopic == topic;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedTopic = topic;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? widget.gradientColors.first
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? widget.gradientColors.first
                                        : const Color(0xFFE5E7EB),
                                  ),
                                ),
                                child: Text(
                                  topic,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: isSelected
                                        ? Colors.white
                                        : const Color(0xFF374151),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),
                        // Difficulty
                        Text(
                          'Difficulty',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1F1F1F),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _DifficultyButton(
                              label: 'Easy',
                              isSelected: selectedDifficulty == 'Easy',
                              color: const Color(0xFF22C55E),
                              onTap: () {
                                setState(() {
                                  selectedDifficulty = 'Easy';
                                });
                              },
                            ),
                            const SizedBox(width: 12),
                            _DifficultyButton(
                              label: 'Medium',
                              isSelected: selectedDifficulty == 'Medium',
                              color: const Color(0xFFF59E0B),
                              onTap: () {
                                setState(() {
                                  selectedDifficulty = 'Medium';
                                });
                              },
                            ),
                            const SizedBox(width: 12),
                            _DifficultyButton(
                              label: 'Hard',
                              isSelected: selectedDifficulty == 'Hard',
                              color: const Color(0xFFEF4444),
                              onTap: () {
                                setState(() {
                                  selectedDifficulty = 'Hard';
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        // Start Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: selectedTopic != null
                                ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) => QuestionScreen(
                                                studentId: 2,
                                                subject: widget.subject,
                                                topic: selectedTopic!,
                                                difficulty: selectedDifficulty,
                                              )),
                                    );
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: selectedTopic != null
                                  ? widget.gradientColors.first
                                  : const Color(0xFFE5E7EB),
                              foregroundColor: selectedTopic != null
                                  ? Colors.white
                                  : const Color(0xFF9CA3AF),
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              selectedTopic != null
                                  ? 'Start Practice'
                                  : 'Select a Topic First',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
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
      // Bottom navigation handled by NavigationPage
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF6B7280),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _DifficultyButton extends StatelessWidget {
  const _DifficultyButton({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE5E7EB),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: isSelected ? Colors.white : color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// Bottom nav moved to lib/widgets/bottom_nav.dart
