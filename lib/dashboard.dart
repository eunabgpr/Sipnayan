import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'config/aoi_config.dart';
import 'progress.dart';
import 'utils/user_error_message.dart';

const Color dashboardBackground = Color(0xFFFBFAF5);
const Color dashboardSurface = Color(0xFFFFFFFF);
const Color dashboardBorder = Color(0xFFE6E0D5);

const Color dashboardPrimary = Color(0xFF245E68);
const Color dashboardSecondary = Color(0xFFF2A11F);
const Color dashboardRed = Color(0xFFB42335);

const Color dashboardText = Color(0xFF171717);
const Color dashboardMutedText = Color(0xFF6F6B68);
const Color dashboardSoftBackground = Color(0xFFF3EFE7);

enum RankTier { warrior, elite, pro, master, grandmaster, legend }

extension RankTierExtension on RankTier {
  String get displayName {
    switch (this) {
      case RankTier.warrior:
        return 'Warrior';
      case RankTier.elite:
        return 'Elite';
      case RankTier.pro:
        return 'Pro';
      case RankTier.master:
        return 'Master';
      case RankTier.grandmaster:
        return 'Grandmaster';
      case RankTier.legend:
        return 'Legend';
    }
  }

  Color get color {
    switch (this) {
      case RankTier.warrior:
        return const Color(0xFF78716C);
      case RankTier.elite:
        return const Color(0xFF22C55E);
      case RankTier.pro:
        return const Color(0xFF3B82F6);
      case RankTier.master:
        return const Color(0xFFF97316);
      case RankTier.grandmaster:
        return const Color(0xFFDC2626);
      case RankTier.legend:
        return const Color(0xFFEA580C);
    }
  }

  Color get backgroundColor {
    switch (this) {
      case RankTier.warrior:
        return const Color(0xFFF5F5F4);
      case RankTier.elite:
        return const Color(0xFFDCFCE7);
      case RankTier.pro:
        return const Color(0xFFDBEAFE);
      case RankTier.master:
        return const Color(0xFFFFEDD5);
      case RankTier.grandmaster:
        return const Color(0xFFFEE2E2);
      case RankTier.legend:
        return const Color(0xFFFFEDD5);
    }
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({
    required this.tier,
    required this.level,
  });

  final RankTier tier;
  final int level;

  String get _levelRoman {
    const romans = ['I', 'II', 'III', 'IV', 'V'];
    return romans[(level - 1).clamp(0, 4)];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: tier.color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${tier.displayName} $_levelRoman',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LeaderboardStudent {
  const _LeaderboardStudent({
    required this.rank,
    required this.userId,
    required this.fullName,
    required this.totalXp,
    required this.currentLevel,
    required this.badges,
    required this.isCurrentUser,
  });

  final int rank;
  final int userId;
  final String fullName;
  final int totalXp;
  final int currentLevel;
  final List<Map<String, dynamic>> badges;
  final bool isCurrentUser;

  factory _LeaderboardStudent.fromJson(Map<String, dynamic> json) {
    final totalXp = int.tryParse(json['total_exp']?.toString() ?? '') ?? 0;

    return _LeaderboardStudent(
      rank: int.tryParse(json['rank']?.toString() ?? '') ?? 0,
      userId: int.tryParse(json['user_id']?.toString() ?? '') ?? 0,
      fullName: json['full_name']?.toString().trim().isNotEmpty == true
          ? json['full_name'].toString().trim()
          : 'Student',
      totalXp: totalXp,
      currentLevel: int.tryParse(json['current_level']?.toString() ?? '') ?? 1,
      badges: _canonicalLeaderboardBadges(totalXp),
      isCurrentUser: json['is_current_user'] == true ||
          json['is_current_user']?.toString() == '1',
    );
  }
}

List<Map<String, dynamic>> _canonicalLeaderboardBadges(int totalXp) {
  const names = [
    'Beginner',
    'Number Explorer',
    'Quick Thinker',
    'Problem Solver',
    'Math Rookie',
    'Rising Scholar',
    'Calculation Pro',
    'Logic Seeker',
    'Math Adventurer',
    'Equation Expert',
    'Geometry Guardian',
    'Algebra Ace',
    'Math Specialist',
    'Knowledge Champion',
    'Math Master',
    'Elite Scholar',
    'Numerical Genius',
    'Grand Solver',
    'Sipnayan Hero',
    'Sipnayan Legend',
  ];
  const thresholds = [
    50,
    100,
    200,
    350,
    500,
    750,
    1000,
    1500,
    2000,
    3000,
    4000,
    5000,
    6500,
    8000,
    10000,
    12000,
    14000,
    16000,
    18000,
    20000,
  ];
  const icons = [
    'beginner',
    'number_explorer',
    'quick_thinker',
    'problem_solver',
    'math_rookie',
    'rising_scholar',
    'calculation_pro',
    'logic_seeker',
    'math_adventurer',
    'equation_expert',
    'geometry_guardian',
    'algebra_ace',
    'math_specialist',
    'knowledge_champion',
    'math_master',
    'elite_scholar',
    'numerical_genius',
    'grand_solver',
    'sipnayan_hero',
    'sipnayan_legend',
  ];
  const colors = [
    '#2E7D32',
    '#1565C0',
    '#6A1B9A',
    '#EF6C00',
    '#00838F',
    '#558B2F',
    '#AD1457',
    '#4527A0',
    '#0277BD',
    '#C62828',
    '#00695C',
    '#283593',
    '#7B1FA2',
    '#F57F17',
    '#1565C0',
    '#4E342E',
    '#00897B',
    '#5E35B1',
    '#D84315',
    '#B8860B',
  ];

  return [
    for (var index = 0; index < thresholds.length; index++)
      if (totalXp >= thresholds[index])
        {
          'badge_id': index + 1,
          'name': names[index],
          'description': 'Reach ${thresholds[index]} XP to earn this badge.',
          'required_xp': thresholds[index],
          'icon': icons[index],
          'color': colors[index],
          'display_order': index + 1,
        },
  ];
}

class DashboardScreen extends StatefulWidget {
  final int studentId;
  final String token;

  const DashboardScreen({
    super.key,
    required this.studentId,
    required this.token,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  String _fullName = 'Student';
  int _currentLevel = 1;
  int _totalXp = 0;
  int _correctAnswers = 0;
  double _accuracy = 0;

  List<_LeaderboardStudent> _leaderboard = [];
  _LeaderboardStudent? _currentStudentRanking;
  String? _leaderboardError;

  String get baseUrl {
    return ApiConfig.baseUrl;
  }

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

      final responses = await Future.wait<http.Response>([
        http.get(
          Uri.parse('$baseUrl/api/practice/progress'),
          headers: headers,
        ),
        http.get(
          Uri.parse('$baseUrl/api/practice/leaderboard'),
          headers: headers,
        ),
      ]);

      final progressResponse = responses[0];
      final leaderboardResponse = responses[1];
      final decodedProgress = jsonDecode(progressResponse.body);

      if (progressResponse.statusCode != 200) {
        throw Exception(
          decodedProgress['message'] ?? 'Failed to load dashboard data.',
        );
      }

      final progress = Map<String, dynamic>.from(decodedProgress['progress']);

      List<_LeaderboardStudent> leaderboard = [];
      _LeaderboardStudent? currentStudentRanking;
      String? leaderboardError;

      try {
        final decodedLeaderboard = jsonDecode(leaderboardResponse.body);

        if (leaderboardResponse.statusCode != 200) {
          if (decodedLeaderboard is Map) {
            final message = decodedLeaderboard['message']?.toString();
            final detail = decodedLeaderboard['error']?.toString();
            leaderboardError = detail != null && detail.isNotEmpty
                ? '${message ?? 'Failed to load leaderboard.'} ($detail)'
                : message ?? 'Failed to load leaderboard.';
          } else {
            leaderboardError = 'Failed to load leaderboard.';
          }
        } else {
          final rawLeaderboard = decodedLeaderboard['leaderboard'];

          if (rawLeaderboard is List) {
            leaderboard = rawLeaderboard
                .whereType<Map>()
                .map((student) {
                  final studentJson = Map<String, dynamic>.from(student);
                  final userId = int.tryParse(
                        studentJson['user_id']?.toString() ?? '',
                      ) ??
                      0;

                  final profileUserId = int.tryParse(
                        progress['user_id']?.toString() ?? '',
                      ) ??
                      widget.studentId;
                  final isProfileStudent = userId == profileUserId ||
                      studentJson['full_name']?.toString() ==
                          progress['full_name']?.toString();

                  if (isProfileStudent) {
                    studentJson['total_exp'] = progress['total_exp'];
                  }

                  return _LeaderboardStudent.fromJson(studentJson);
                })
                .take(5)
                .toList();
          }

          final rawCurrentStudent = decodedLeaderboard['current_student'];

          if (rawCurrentStudent is Map) {
            final studentJson = Map<String, dynamic>.from(rawCurrentStudent);
            final userId = int.tryParse(
                  studentJson['user_id']?.toString() ?? '',
                ) ??
                0;

            final profileUserId = int.tryParse(
                  progress['user_id']?.toString() ?? '',
                ) ??
                widget.studentId;
            final isProfileStudent = userId == profileUserId ||
                studentJson['full_name']?.toString() ==
                    progress['full_name']?.toString();

            if (isProfileStudent) {
              studentJson['total_exp'] = progress['total_exp'];
            }

            currentStudentRanking = _LeaderboardStudent.fromJson(studentJson);
          }
        }
      } catch (_) {
        leaderboardError = 'Failed to read leaderboard data.';
      }

      if (!mounted) return;

      setState(() {
        _fullName = progress['full_name']?.toString() ?? 'Student';

        _currentLevel = int.tryParse(
              progress['current_level'].toString(),
            ) ??
            1;

        _totalXp = int.tryParse(
              progress['total_exp'].toString(),
            ) ??
            0;

        _correctAnswers = int.tryParse(
              progress['correct_answers'].toString(),
            ) ??
            0;

        _accuracy = double.tryParse(
              progress['accuracy'].toString(),
            ) ??
            0;

        _leaderboard = leaderboard;
        _currentStudentRanking = currentStudentRanking;
        _leaderboardError = leaderboardError;

        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = userFriendlyError(error);

        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: dashboardBackground,
      body: Stack(
        children: [
          const _BackgroundGlow(),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _fetchDashboardData,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      12,
                      18,
                      18,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _buildDashboardContent(theme),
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

  Widget _buildDashboardContent(ThemeData theme) {
    if (_isLoading) {
      return const SizedBox(
        height: 500,
        child: Center(
          child: CircularProgressIndicator(
            color: dashboardPrimary,
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return SizedBox(
        height: 500,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 46,
                color: dashboardRed,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _fetchDashboardData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          fullName: _fullName,
          currentLevel: _currentLevel,
        ),
        const SizedBox(height: 18),
        _XpCard(
          token: widget.token,
          totalXp: _totalXp,
          currentLevel: _currentLevel,
        ),
        const SizedBox(height: 16),
        _StatsRow(
          correctAnswers: _correctAnswers,
          accuracy: _accuracy,
        ),
        const SizedBox(height: 16),
        const _DailyChallengeCard(),
        const SizedBox(height: 14),
        const _TipBanner(),
        const SizedBox(height: 18),
        _LeaderboardSection(
          students: _leaderboard,
          currentStudent: _currentStudentRanking,
          errorMessage: _leaderboardError,
          onRetry: _fetchDashboardData,
        ),
        const SizedBox(height: 18),
        Text(
          'Quick Practice',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        const _QuickPracticeGrid(),
        const SizedBox(height: 74),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String fullName;
  final int currentLevel;

  const _Header({
    required this.fullName,
    required this.currentLevel,
  });

  String get firstName {
    final trimmedName = fullName.trim();

    if (trimmedName.isEmpty) {
      return 'Student';
    }

    return trimmedName.split(' ').first;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kumusta,',
                style: TextStyle(
                  color: dashboardPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                firstName,
                style: const TextStyle(
                  color: dashboardText,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: dashboardSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: dashboardBorder,
            ),
          ),
          child: Text(
            'Lv.$currentLevel',
            style: const TextStyle(
              color: dashboardPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _XpCard extends StatelessWidget {
  final String token;
  final int totalXp;
  final int currentLevel;

  const _XpCard({
    required this.token,
    required this.totalXp,
    required this.currentLevel,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProgressScreen(
              token: token,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: dashboardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: dashboardBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total XP',
                        style: TextStyle(
                          color: dashboardMutedText,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '$totalXp',
                        style: TextStyle(
                          color: dashboardPrimary,
                          fontSize: 34,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4F4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFF0CDD2),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        color: dashboardRed,
                        size: 18,
                      ),
                      SizedBox(width: 5),
                      Text(
                        '1',
                        style: TextStyle(
                          color: dashboardRed,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'day streak',
                        style: TextStyle(
                          color: dashboardRed,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: (totalXp % 100) / 100,
                minHeight: 8,
                backgroundColor: dashboardSoftBackground,
                valueColor: AlwaysStoppedAnimation<Color>(
                  dashboardPrimary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${100 - (totalXp % 100)} XP to Lv.${currentLevel + 1}',
                style: TextStyle(
                  color: dashboardMutedText,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int correctAnswers;
  final double accuracy;
  const _StatsRow({
    required this.correctAnswers,
    required this.accuracy,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.check_circle_rounded,
            iconColor: dashboardPrimary,
            iconBg: Colors.transparent,
            value: '$correctAnswers',
            label: 'Correct',
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.bar_chart_rounded,
            iconColor: dashboardSecondary,
            iconBg: Colors.transparent,
            value: '${accuracy.toStringAsFixed(0)}%',
            label: 'Accuracy',
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.emoji_events_rounded,
            iconColor: dashboardRed,
            iconBg: Colors.transparent,
            value: '0',
            label: 'Badges',
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 105,
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: dashboardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dashboardBorder,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: iconColor,
            size: 20,
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(
              color: dashboardText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: dashboardMutedText,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: dashboardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dashboardBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.flash_on_rounded,
              color: dashboardSecondary,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Challenge',
                  style: TextStyle(
                    color: dashboardText,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "Complete today's challenge for +50 XP",
                  style: TextStyle(
                    color: dashboardMutedText,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: dashboardMutedText,
          ),
        ],
      ),
    );
  }
}

class _TipBanner extends StatelessWidget {
  const _TipBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: dashboardSoftBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: dashboardSecondary,
            size: 18,
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Each subject builds on others — try them all!',
              style: TextStyle(
                color: dashboardMutedText,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardSection extends StatelessWidget {
  const _LeaderboardSection({
    required this.students,
    required this.currentStudent,
    required this.errorMessage,
    required this.onRetry,
  });

  final List<_LeaderboardStudent> students;
  final _LeaderboardStudent? currentStudent;
  final String? errorMessage;
  final Future<void> Function() onRetry;

  bool get _showCurrentStudentSeparately {
    final student = currentStudent;

    if (student == null || student.rank <= 10) {
      return false;
    }

    return !students.any((entry) => entry.userId == student.userId);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Leaderboard',
          style: TextStyle(
            color: dashboardText,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'All-time XP ranking',
          style: TextStyle(
            color: dashboardMutedText,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: dashboardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: dashboardBorder,
            ),
          ),
          child: _buildContent(),
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.leaderboard_outlined,
              color: dashboardMutedText,
              size: 34,
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: dashboardMutedText,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (students.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(
              Icons.emoji_events_outlined,
              color: dashboardSecondary,
              size: 36,
            ),
            SizedBox(height: 8),
            Text(
              'No leaderboard entries yet.',
              style: TextStyle(
                color: dashboardMutedText,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    final rows = <Widget>[];

    for (var index = 0; index < students.length; index++) {
      if (index > 0) {
        rows.add(const _DividerLine());
      }

      rows.add(_LeaderboardRow(student: students[index]));
    }

    if (_showCurrentStudentSeparately) {
      rows.add(
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Expanded(child: Divider(color: dashboardBorder)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'Your rank',
                  style: TextStyle(
                    color: dashboardMutedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(child: Divider(color: dashboardBorder)),
            ],
          ),
        ),
      );
      rows.add(_LeaderboardRow(student: currentStudent!));
    }

    return Column(children: rows);
  }
}

class _LeaderboardPodiumEntry extends StatelessWidget {
  const _LeaderboardPodiumEntry({
    required this.rank,
    required this.name,
    required this.xp,
    required this.circleLabel,
    required this.circleColor,
    required this.podiumColor,
    required this.heightFactor,
    required this.rankTier,
    required this.rankLevel,
    this.crown = false,
  });

  final String rank;
  final String name;
  final String xp;
  final String circleLabel;
  final Color circleColor;
  final Color podiumColor;
  final double heightFactor;
  final RankTier rankTier;
  final int rankLevel;
  final bool crown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (crown) ...[
          const Icon(Icons.emoji_events_rounded,
              color: Color(0xFFFFC107), size: 24),
          const SizedBox(height: 4),
        ],
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: circleColor,
            boxShadow: [
              BoxShadow(
                color: circleColor.withOpacity(0.25),
                blurRadius: 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Text(
              circleLabel,
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(name,
            style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        _RankBadge(tier: rankTier, level: rankLevel),
        const SizedBox(height: 4),
        Text(xp,
            style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 64 * heightFactor,
          decoration: BoxDecoration(
            color: podiumColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              rank,
              style: theme.textTheme.titleLarge?.copyWith(
                color: circleColor,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.student,
  });

  final _LeaderboardStudent student;

  static const List<Color> _badgeColors = [
    Color(0xFFFFF0F1),
    Color(0xFFF0F5F6),
    Color(0xFFF6F0FF),
    Color(0xFFFFF5E9),
    Color(0xFFEFF8F3),
  ];

  String get _initial {
    final name = student.fullName.trim();
    return name.isEmpty ? 'S' : name[0].toUpperCase();
  }

  String get _formattedXp {
    final digits = student.totalXp.toString();
    final buffer = StringBuffer();

    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[index]);
    }

    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: student.isCurrentUser
          ? dashboardPrimary.withOpacity(0.07)
          : Colors.transparent,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: student.rank == 1
                  ? const Color(0xFFFFF5E7)
                  : const Color(0xFFF1F5F5),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              '${student.rank}',
              style: TextStyle(
                color:
                    student.rank == 1 ? dashboardSecondary : dashboardPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _badgeColors[student.userId.abs() % _badgeColors.length],
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              _initial,
              style: const TextStyle(
                color: dashboardRed,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.fullName,
                  style: const TextStyle(
                    color: dashboardText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (student.badges.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: student.badges.map((badge) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _EarnedBadgeChip(
                            badge: badge,
                            onTap: () => _showLeaderboardBadgeDetails(
                              context,
                              badge,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: dashboardPrimary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Level ${student.currentLevel}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formattedXp,
            style: const TextStyle(
              color: dashboardMutedText,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 3),
          const Text(
            'xp',
            style: TextStyle(
              color: dashboardMutedText,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _EarnedBadgeChip extends StatelessWidget {
  const _EarnedBadgeChip({required this.badge, required this.onTap});

  final Map<String, dynamic> badge;
  final VoidCallback onTap;

  IconData get _icon {
    switch (badge['icon']?.toString()) {
      case 'beginner':
        return Icons.flag_rounded;
      case 'number_explorer':
        return Icons.explore_rounded;
      case 'quick_thinker':
        return Icons.bolt_rounded;
      case 'problem_solver':
        return Icons.build_rounded;
      case 'math_rookie':
        return Icons.auto_awesome_rounded;
      case 'rising_scholar':
        return Icons.trending_up_rounded;
      case 'calculation_pro':
        return Icons.calculate_rounded;
      case 'logic_seeker':
        return Icons.psychology_rounded;
      case 'math_adventurer':
        return Icons.explore_rounded;
      case 'equation_expert':
        return Icons.functions_rounded;
      case 'geometry_guardian':
        return Icons.shield_rounded;
      case 'math_specialist':
        return Icons.stars_rounded;
      case 'knowledge_champion':
        return Icons.emoji_events_rounded;
      case 'math_master':
        return Icons.military_tech_rounded;
      case 'elite_scholar':
        return Icons.workspace_premium_rounded;
      case 'numerical_genius':
        return Icons.lightbulb_rounded;
      case 'grand_solver':
        return Icons.diamond_rounded;
      case 'sipnayan_hero':
        return Icons.shield_moon_rounded;
      case 'sipnayan_legend':
        return Icons.workspace_premium_rounded;
      default:
        return Icons.school_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _parseBadgeColor(badge['color']?.toString());

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: badgeColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: badgeColor),
        ),
        child: Icon(
          _icon,
          size: 16,
          color: badgeColor,
        ),
      ),
    );
  }

  Color _parseBadgeColor(String? value) {
    final normalized = (value ?? '').replaceFirst('#', '');
    final parsed = int.tryParse(
      normalized.length == 6 ? 'FF$normalized' : normalized,
      radix: 16,
    );
    return parsed == null ? const Color(0xFF245E68) : Color(parsed);
  }
}

void _showLeaderboardBadgeDetails(
  BuildContext context,
  Map<String, dynamic> badge,
) {
  final displayName = _displayBadgeName(badge);

  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(displayName),
        content: Text(
          badge['description']?.toString() ?? '',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}

String _displayBadgeName(Map<String, dynamic> badge) {
  const names = [
    'Beginner',
    'Number Explorer',
    'Quick Thinker',
    'Problem Solver',
    'Math Rookie',
    'Rising Scholar',
    'Calculation Pro',
    'Logic Seeker',
    'Math Adventurer',
    'Equation Expert',
    'Geometry Guardian',
    'Algebra Ace',
    'Math Specialist',
    'Knowledge Champion',
    'Math Master',
    'Elite Scholar',
    'Numerical Genius',
    'Grand Solver',
    'Sipnayan Hero',
    'Sipnayan Legend',
  ];
  final order = int.tryParse(badge['display_order']?.toString() ?? '') ?? 0;
  final index = order - 1;
  return index >= 0 && index < names.length
      ? names[index]
      : badge['name']?.toString() ?? 'Badge';
}

class _DividerLine extends StatelessWidget {
  const _DividerLine();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: const Color(0xFFDCD5FF).withOpacity(0.8),
    );
  }
}

class _QuickPracticeGrid extends StatelessWidget {
  const _QuickPracticeGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.45,
      children: const [
        _PracticeTile(
          icon: Icons.calculate_rounded,
          iconColor: dashboardSecondary,
          iconBg: Color(0xFFFFF5E9),
          title: 'Arithmetic',
          subtitle: '',
        ),
        _PracticeTile(
          icon: Icons.change_history_rounded,
          iconColor: dashboardRed,
          iconBg: Color(0xFFFFEFF1),
          title: 'Geometry',
          subtitle: '',
        ),
        _PracticeTile(
          icon: Icons.code_rounded,
          iconColor: dashboardSecondary,
          iconBg: Color(0xFFFFF5E9),
          title: 'Algebra',
          subtitle: '',
        ),
        _PracticeTile(
          icon: Icons.insert_chart_rounded,
          iconColor: dashboardPrimary,
          iconBg: Color(0xFFF0F5F6),
          title: 'Math Lit',
          subtitle: '',
        ),
      ],
    );
  }
}

class _PracticeTile extends StatelessWidget {
  const _PracticeTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        // Add navigation later.
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: dashboardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: dashboardBorder,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 23,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: dashboardText,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackgroundGlow extends StatelessWidget {
  const _BackgroundGlow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -70,
            left: -60,
            child: _GlowBlob(
              color: theme.colorScheme.primary.withOpacity(0.12),
              size: 180,
            ),
          ),
          Positioned(
            top: 140,
            right: -80,
            child: _GlowBlob(
              color: theme.colorScheme.secondary.withOpacity(0.10),
              size: 220,
            ),
          ),
          Positioned(
            bottom: 180,
            left: 10,
            child: _GlowBlob(
              color: theme.colorScheme.tertiary.withOpacity(0.08),
              size: 160,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.color, required this.size});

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
          colors: [color, Colors.transparent],
        ),
      ),
    );
  }
}
