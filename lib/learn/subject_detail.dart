import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/aoi_config.dart';
import '../services/offline_practice_service.dart';
import '../utils/user_error_message.dart';
import 'question_screen.dart';
import 'student_reviewer_list_screen.dart';

const Color subjectBackground = Color(0xFFFBFAF5);
const Color subjectSurface = Color(0xFFFFFFFF);
const Color subjectBorder = Color(0xFFE6E0D5);

const Color subjectText = Color(0xFF171717);
const Color subjectMuted = Color(0xFF6F6B68);
const Color subjectSoft = Color(0xFFF3EFE7);

const Color subjectGreen = Color(0xFF27865A);
const Color subjectYellow = Color(0xFFF2A11F);
const Color subjectRed = Color(0xFFB42335);

class SubjectDetailScreen extends StatefulWidget {
  const SubjectDetailScreen({
    super.key,
    required this.studentId,
    required this.token,
    required this.subject,
    required this.topics,
    required this.gradientColors,
  });

  final int studentId;
  final String token;
  final String subject;
  final List<String> topics;
  final List<Color> gradientColors;

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  final _offlinePractice = OfflinePracticeService.instance;

  String? selectedTopic;
  String selectedDifficulty = 'Easy';

  bool _isLoadingStats = true;
  String? _statsError;

  int _questionsSolved = 0;
  int _correctAnswers = 0;
  int _practiceCompleted = 0;
  int _subjectXp = 0;
  double _accuracy = 0;

  String get baseUrl {
    return ApiConfig.baseUrl;
  }

  Color get primaryColor {
    if (widget.gradientColors.isEmpty) {
      return const Color(0xFF245E68);
    }

    return widget.gradientColors.first;
  }

  Color get secondaryColor {
    if (widget.gradientColors.length < 2) {
      return primaryColor;
    }

    return widget.gradientColors[1];
  }

  @override
  void initState() {
    super.initState();
    _fetchSubjectStats();
  }

  Future<void> _fetchSubjectStats() async {
    if (!mounted) return;

    setState(() {
      _isLoadingStats = true;
      _statsError = null;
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
          message ?? 'Unable to load subject progress.',
        );
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception('Invalid progress response.');
      }

      final rawSubjects = decodedBody['subjects'];

      Map<String, dynamic>? subjectData;

      if (rawSubjects is List) {
        for (final item in rawSubjects) {
          if (item is! Map) continue;

          final data = Map<String, dynamic>.from(item);

          if (data['subject']?.toString() == widget.subject) {
            subjectData = data;
            break;
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _questionsSolved = _toInt(
          subjectData?['total'],
        );

        _correctAnswers = _toInt(
          subjectData?['completed'],
        );

        _practiceCompleted = _toInt(
          subjectData?['practices_completed'],
        );

        _subjectXp = _toInt(
          subjectData?['xp'],
        );

        _accuracy = _toDouble(
          subjectData?['accuracy'],
        );

        _isLoadingStats = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _statsError = userFriendlyError(error);

        _isLoadingStats = false;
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

  double _toDouble(
    dynamic value, {
    double defaultValue = 0,
  }) {
    if (value is double) return value;
    if (value is num) return value.toDouble();

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        defaultValue;
  }

  Future<void> _startPractice() async {
    if (selectedTopic == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionScreen(
          studentId: widget.studentId,
          token: widget.token,
          subject: widget.subject,
          topic: selectedTopic!,
          difficulty: selectedDifficulty,
        ),
      ),
    );

    await _fetchSubjectStats();
  }

  Future<void> _prefetchPractice(String topic, String difficulty) {
    return _offlinePractice.prefetchPractice(
      studentId: widget.studentId,
      token: widget.token,
      subject: widget.subject,
      topic: topic,
      difficulty: difficulty,
    );
  }

  Future<void> _openReviewNotes(String topic) async {
    final startPractice = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StudentReviewerListScreen(
          studentId: widget.studentId,
          token: widget.token,
          subject: widget.subject,
          topic: topic,
          primaryColor: primaryColor,
        ),
      ),
    );

    if (startPractice == true && mounted) {
      setState(() {
        selectedTopic = topic;
      });
    }
  }

  IconData _subjectIcon() {
    switch (widget.subject) {
      case 'Arithmetic':
        return Icons.calculate_rounded;
      case 'Algebra':
        return Icons.functions_rounded;
      case 'Geometry':
        return Icons.category_rounded;
      case 'Math Literacy':
        return Icons.auto_graph_rounded;
      default:
        return Icons.menu_book_rounded;
    }
  }

  String _subjectDescription() {
    switch (widget.subject) {
      case 'Arithmetic':
        return 'Strengthen your number skills through guided practice.';
      case 'Algebra':
        return 'Build confidence with expressions, equations, and functions.';
      case 'Geometry':
        return 'Explore shapes, measurements, angles, and coordinates.';
      case 'Math Literacy':
        return 'Apply mathematics to practical and everyday situations.';
      default:
        return 'Choose a topic and difficulty to begin practicing.';
    }
  }

  String _topicDescription(String topic) {
    switch (topic) {
      case 'Basic Operations':
        return 'Addition, subtraction, multiplication, and division';
      case 'Fractions':
        return 'Work with fractional values and operations';
      case 'Decimals':
        return 'Practice decimal calculations and comparisons';
      case 'Ratios':
        return 'Understand proportional relationships';
      case 'Percentages':
        return 'Solve percentage-based problems';
      case 'Quadratic Functions — Modeling, Graphing, and Transformations':
        return 'Model, graph, and transform quadratic functions';
      case 'Solving Quadratic Equations':
        return 'Solve quadratic equations using different methods';
      case 'Properties of Trapezoids and Kites':
        return 'Study the sides, angles, and diagonals of trapezoids and kites';
      case 'Triangle Congruence, CPCTC, and Two-Column Proofs':
        return 'Prove triangle congruence and justify corresponding parts';
      case 'Money & Finance':
        return 'Apply mathematics to money and budgeting';
      case 'Graphs & Charts':
        return 'Read and interpret visual data';
      case 'Measurement':
        return 'Use units and measurement in practical situations';
      case 'Data Interpretation':
        return 'Analyze and understand numerical information';
      case 'Time & Schedules':
        return 'Solve problems involving time and schedules';
      default:
        return 'Practice this topic through guided questions';
    }
  }

  int _questionCountForDifficulty() {
    switch (selectedDifficulty) {
      case 'Medium':
        return 15;
      case 'Hard':
        return 20;
      default:
        return 10;
    }
  }

  String _estimatedTime() {
    switch (selectedDifficulty) {
      case 'Medium':
        return '8–12 min';
      case 'Hard':
        return '12–18 min';
      default:
        return '5–8 min';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: subjectBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: subjectBackground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: subjectText,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          widget.subject,
          style: const TextStyle(
            color: subjectText,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh progress',
            onPressed: _isLoadingStats ? null : _fetchSubjectStats,
            icon: Icon(
              Icons.refresh_rounded,
              color: primaryColor,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchSubjectStats,
        color: primaryColor,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                18,
                8,
                18,
                36,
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
                        _buildHeroCard(),
                        const SizedBox(height: 18),
                        _buildStatsSection(),
                        const SizedBox(height: 28),
                        const _SectionHeading(
                          title: 'Choose a Topic',
                          subtitle: 'Select what you want to practice today.',
                        ),
                        const SizedBox(height: 14),
                        _buildTopicList(),
                        const SizedBox(height: 28),
                        const _SectionHeading(
                          title: 'Select Difficulty',
                          subtitle:
                              'Choose the challenge level that suits you.',
                        ),
                        const SizedBox(height: 14),
                        _buildDifficultyList(),
                        if (selectedTopic != null) ...[
                          const SizedBox(height: 28),
                          _buildPracticeSummary(),
                        ],
                        const SizedBox(height: 24),
                        _buildStartButton(),
                        const SizedBox(height: 80),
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

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primaryColor,
            secondaryColor,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withOpacity(0.22),
              ),
            ),
            child: Icon(
              _subjectIcon(),
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.subject,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _subjectDescription(),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.88),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    if (_isLoadingStats) {
      return Container(
        height: 130,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: subjectSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: subjectBorder,
          ),
        ),
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    if (_statsError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: subjectSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFF0CDD2),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: subjectRed,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              _statsError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: subjectMuted,
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _fetchSubjectStats,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Two columns fit comfortably on normal phone widths. Only stack the
        // cards on unusually narrow layouts.
        final useTwoColumns = constraints.maxWidth >= 260;

        final cards = [
          _StatCard(
            icon: Icons.task_alt_rounded,
            label: 'Questions Solved',
            value: '$_questionsSolved',
            color: primaryColor,
          ),
          _StatCard(
            icon: Icons.check_circle_rounded,
            label: 'Correct Answers',
            value: '$_correctAnswers',
            color: subjectGreen,
          ),
          _StatCard(
            icon: Icons.local_fire_department_rounded,
            label: 'Practices',
            value: '$_practiceCompleted',
            color: subjectRed,
          ),
          _StatCard(
            icon: Icons.stars_rounded,
            label: 'Subject XP',
            value: '$_subjectXp',
            color: subjectYellow,
          ),
        ];

        if (!useTwoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int index = 0; index < cards.length; index++) ...[
                cards[index],
                if (index < cards.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        }

        return Column(
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 12),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: 12),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopicList() {
    return Column(
      children: widget.topics.map((topic) {
        final isSelected = selectedTopic == topic;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                setState(() {
                  selectedTopic = topic;
                });
                unawaited(_prefetchPractice(topic, selectedDifficulty));
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor.withOpacity(0.08)
                      : subjectSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected ? primaryColor : subjectBorder,
                    width: isSelected ? 1.6 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 7),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isSelected ? primaryColor : subjectSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: isSelected ? Colors.white : primaryColor,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic,
                            style: const TextStyle(
                              color: subjectText,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _topicDescription(topic),
                            style: const TextStyle(
                              color: subjectMuted,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 5),
                          TextButton.icon(
                            onPressed: () => _openReviewNotes(topic),
                            style: TextButton.styleFrom(
                              foregroundColor: primaryColor,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              alignment: Alignment.centerLeft,
                            ),
                            icon: const Icon(
                              Icons.auto_stories_outlined,
                              size: 17,
                            ),
                            label: const Text(
                              'Review Notes',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: isSelected
                          ? Icon(
                              Icons.check_circle_rounded,
                              key: const ValueKey(
                                'selected',
                              ),
                              color: primaryColor,
                            )
                          : const Icon(
                              Icons.chevron_right_rounded,
                              key: ValueKey(
                                'unselected',
                              ),
                              color: subjectMuted,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDifficultyList() {
    return Column(
      children: [
        _DifficultyCard(
          label: 'Easy',
          description: 'Recommended for beginners',
          icon: Icons.sentiment_satisfied_alt_rounded,
          color: subjectGreen,
          isSelected: selectedDifficulty == 'Easy',
          onTap: () {
            setState(() {
              selectedDifficulty = 'Easy';
            });
            if (selectedTopic != null) {
              unawaited(_prefetchPractice(selectedTopic!, 'Easy'));
            }
          },
        ),
        const SizedBox(height: 10),
        _DifficultyCard(
          label: 'Medium',
          description: 'A balanced challenge',
          icon: Icons.bolt_rounded,
          color: subjectYellow,
          isSelected: selectedDifficulty == 'Medium',
          onTap: () {
            setState(() {
              selectedDifficulty = 'Medium';
            });
            if (selectedTopic != null) {
              unawaited(_prefetchPractice(selectedTopic!, 'Medium'));
            }
          },
        ),
        const SizedBox(height: 10),
        _DifficultyCard(
          label: 'Hard',
          description: 'For advanced practice',
          icon: Icons.local_fire_department_rounded,
          color: subjectRed,
          isSelected: selectedDifficulty == 'Hard',
          onTap: () {
            setState(() {
              selectedDifficulty = 'Hard';
            });
            if (selectedTopic != null) {
              unawaited(_prefetchPractice(selectedTopic!, 'Hard'));
            }
          },
        ),
      ],
    );
  }

  Widget _buildPracticeSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: subjectSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: primaryColor.withOpacity(0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Practice Summary',
            style: TextStyle(
              color: subjectText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          _SummaryRow(
            icon: Icons.menu_book_rounded,
            label: 'Topic',
            value: selectedTopic!,
            color: primaryColor,
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            icon: Icons.speed_rounded,
            label: 'Difficulty',
            value: selectedDifficulty,
            color: _difficultyColor(
              selectedDifficulty,
            ),
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            icon: Icons.help_outline_rounded,
            label: 'Questions',
            value: '${_questionCountForDifficulty()} questions',
            color: primaryColor,
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            icon: Icons.timer_outlined,
            label: 'Estimated time',
            value: _estimatedTime(),
            color: primaryColor,
          ),
          if (_questionsSolved > 0) ...[
            const SizedBox(height: 12),
            _SummaryRow(
              icon: Icons.insights_rounded,
              label: 'Current accuracy',
              value: '${_accuracy.toStringAsFixed(0)}%',
              color: subjectGreen,
            ),
          ],
        ],
      ),
    );
  }

  Color _difficultyColor(String difficulty) {
    switch (difficulty) {
      case 'Medium':
        return subjectYellow;
      case 'Hard':
        return subjectRed;
      default:
        return subjectGreen;
    }
  }

  Widget _buildStartButton() {
    final canStart = selectedTopic != null;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: canStart ? _startPractice : null,
        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,
          disabledBackgroundColor: const Color(0xFFE5E1D8),
          disabledForegroundColor: const Color(0xFF96908A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
          elevation: canStart ? 2 : 0,
        ),
        icon: Icon(
          canStart ? Icons.play_arrow_rounded : Icons.touch_app_outlined,
        ),
        label: Text(
          canStart ? 'Start Practice' : 'Select a Topic First',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: subjectText,
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: subjectMuted,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(
        minHeight: 112,
      ),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: subjectSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: subjectBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: subjectMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.08) : subjectSurface,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: isSelected ? color : subjectBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: color,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: subjectText,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: const TextStyle(
                        color: subjectMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: isSelected ? color : subjectMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: subjectMuted,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: subjectText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
