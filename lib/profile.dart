import 'dart:convert';

import 'package:flutter/material.dart' hide Badge;
import 'package:http/http.dart' as http;

import 'config/aoi_config.dart';
import 'screens/login.dart';
import 'utils/user_error_message.dart';
import 'theme_controller.dart';
import 'services/badge_service.dart';

class ProfileScreen extends StatefulWidget {
  final int studentId;
  final String token;

  const ProfileScreen({
    super.key,
    required this.studentId,
    required this.token,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  String _fullName = 'Student';
  String _studentNumber = '';
  int _currentLevel = 1;
  int _totalXp = 0;
  int _totalQuestions = 0;
  int _correctAnswers = 0;
  int _totalPractices = 0;
  double _accuracy = 0;
  BadgeSnapshot? _badgeSnapshot;
  String? _badgeError;

  String get baseUrl {
    return ApiConfig.baseUrl;
  }

  String get _initial {
    final trimmedName = _fullName.trim();

    if (trimmedName.isEmpty) {
      return 'S';
    }

    return trimmedName[0].toUpperCase();
  }

  int get _xpWithinLevel => _totalXp % 100;

  int get _xpRemaining {
    final remaining = 100 - _xpWithinLevel;

    return remaining == 0 ? 100 : remaining;
  }

  double get _levelProgress => _xpWithinLevel / 100;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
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
          message ?? 'Failed to load profile.',
        );
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception('Invalid profile response.');
      }

      final rawProgress = decodedBody['progress'];

      if (rawProgress is! Map) {
        throw Exception('Progress data is missing.');
      }

      final progress = Map<String, dynamic>.from(rawProgress);

      if (!mounted) return;

      setState(() {
        _fullName = progress['full_name']?.toString() ?? 'Student';

        _studentNumber = progress['student_number']?.toString() ?? '';

        _currentLevel = _toInt(
          progress['current_level'],
          defaultValue: 1,
        );

        _totalXp = _toInt(
          progress['total_exp'],
        );

        _totalQuestions = _toInt(
          progress['total_questions_answered'],
        );

        _correctAnswers = _toInt(
          progress['correct_answers'],
        );

        _totalPractices = _toInt(
          progress['total_practice_completed'],
        );

        _accuracy = _toDouble(
          progress['accuracy'],
        );

        _isLoading = false;
      });

      try {
        final badgeResult = await BadgeService.instance.synchronize(
          studentId: widget.studentId,
          token: widget.token,
        );

        if (!mounted) return;

        setState(() {
          _badgeSnapshot = badgeResult.snapshot;
          _badgeError = null;
        });

        if (badgeResult.newlyEarned.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _showNewBadgesDialog(badgeResult.newlyEarned);
            }
          });
        }
      } catch (error) {
        if (!mounted) return;

        setState(() {
          _badgeError = userFriendlyError(error);
        });
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = userFriendlyError(error);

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

  double _toDouble(
    dynamic value, {
    double defaultValue = 0,
  }) {
    if (value is double) return value;
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? defaultValue;
  }

  Future<void> _signOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text(
            'Are you sure you want to sign out?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Sign Out',
                style: TextStyle(
                  color: Color(0xFFEF4444),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldSignOut != true || !mounted) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFBFAF5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: theme.colorScheme.primary,
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: _isLoading ? null : _fetchProfile,
            icon: const Icon(Icons.refresh_rounded),
          ),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController.mode,
            builder: (context, mode, _) {
              final isDark = mode == ThemeMode.dark;

              return IconButton(
                tooltip: isDark ? 'Switch to light' : 'Switch to dark',
                icon: Icon(
                  isDark ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: ThemeController.toggle,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              20,
              12,
              20,
              20,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _buildContent(theme),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ThemeData theme) {
    if (_isLoading) {
      return const SizedBox(
        height: 500,
        child: Center(
          child: CircularProgressIndicator(),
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
                size: 48,
                color: Color(0xFFEF4444),
              ),
              const SizedBox(height: 12),
              Text(
                'Unable to load profile',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _fetchProfile,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProfileCard(theme),
        const SizedBox(height: 18),
        Text(
          'Achievements (${_badgeSnapshot?.earnedBadges.length ?? 0}/20)',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        _buildAchievements(theme),
        const SizedBox(height: 12),
        _buildBadgeProgress(theme),
        const SizedBox(height: 18),
        Text(
          'Stats',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        _buildStats(theme),
        const SizedBox(height: 18),
        Center(
          child: OutlinedButton.icon(
            onPressed: _signOut,
            icon: const Icon(
              Icons.logout,
              color: Color(0xFFEF4444),
            ),
            label: const Text(
              'Sign Out',
              style: TextStyle(
                color: Color(0xFFEF4444),
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(
                color: Color(0xFFEF4444),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 14,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildProfileCard(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF245E68),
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
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF2A11F),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              _initial,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _fullName,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (_studentNumber.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _studentNumber,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.85),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.rocket_launch,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text(
                  'Level $_currentLevel',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  'Level $_currentLevel Progress',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _levelProgress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_xpWithinLevel/100 XP • '
                  '$_xpRemaining XP to Level ${_currentLevel + 1}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievements(ThemeData theme) {
    final snapshot = _badgeSnapshot;

    if (_badgeError != null && snapshot == null) {
      return _BadgeStatus(
        icon: Icons.cloud_off_rounded,
        message: _badgeError!,
      );
    }

    if (snapshot == null || snapshot.badges.isEmpty) {
      return const _BadgeStatus(
        icon: Icons.workspace_premium_outlined,
        message: 'No badges available yet.',
      );
    }

    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 4),
        itemCount: snapshot.badges.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final badge = snapshot.badges[index];

          return GestureDetector(
            onTap: () => _showBadgeDetails(badge),
            child: Container(
              width: 156,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFE6E0D5),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: badge.earned
                          ? const Color(0xFFF3EFE7)
                          : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      badge.earned
                          ? _badgeIcon(badge.icon)
                          : Icons.lock_rounded,
                      color: badge.earned
                          ? _parseBadgeColor(badge.color)
                          : const Color(0xFF9CA3AF),
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    badge.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: badge.earned
                          ? const Color(0xFF171717)
                          : const Color(0xFF9CA3AF),
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    badge.effectiveRequiredXp > 0
                        ? '${_formatXp(badge.effectiveRequiredXp)} XP'
                        : 'Requirement unavailable',
                    style: TextStyle(
                      color: badge.earned
                          ? const Color(0xFF6F6B68)
                          : const Color(0xFF9CA3AF),
                      fontSize: 11,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBadgeProgress(ThemeData theme) {
    final snapshot = _badgeSnapshot;
    final nextBadge = snapshot?.nextBadge;

    if (snapshot == null || nextBadge == null) {
      return Text(
        snapshot == null
            ? 'Badge progress is unavailable.'
            : 'All badges earned.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.65),
        ),
      );
    }

    final previousXp = snapshot.currentBadge?.effectiveRequiredXp ?? 0;
    final range = nextBadge.effectiveRequiredXp - previousXp;
    final progress = range <= 0
        ? 1.0
        : ((snapshot.totalXp - previousXp) / range).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Next badge: ${nextBadge.displayName}',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: progress, minHeight: 8),
          const SizedBox(height: 6),
          Text(
            '${_formatXp(snapshot.totalXp)} / ${_formatXp(nextBadge.effectiveRequiredXp)} XP',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  void _showNewBadgesDialog(List<Badge> badges) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Badge earned!'),
          content: Text(
            badges.length == 1
                ? 'You earned ${badges.first.displayName}.'
                : 'You earned ${badges.length} new badges.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }

  void _showBadgeDetails(Badge badge) {
    final requiredXp = badge.effectiveRequiredXp;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(badge.displayName),
          content: Text(
            '${badge.description}\n\n'
            '${requiredXp > 0 ? 'How to earn: Reach ${_formatXp(requiredXp)} XP' : 'How to earn: Complete math activities'}\n'
            '${badge.earned ? 'Earned: ${_formatDate(badge.earnedAt)}' : 'Locked'}',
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

  IconData _badgeIcon(String icon) {
    switch (icon) {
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
      case 'geometry_guardian':
        return Icons.shield_rounded;
      case 'algebra_ace':
        return Icons.functions_rounded;
      case 'sipnayan_legend':
        return Icons.workspace_premium_rounded;
      default:
        return Icons.school_rounded;
    }
  }

  String _formatXp(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ',',
        );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Not earned';
    return '${value.month}/${value.day}/${value.year}';
  }

  Color _parseBadgeColor(String value) {
    final normalized = value.replaceFirst('#', '');
    final parsed = int.tryParse(
      normalized.length == 6 ? 'FF$normalized' : normalized,
      radix: 16,
    );
    return parsed == null ? const Color(0xFF245E68) : Color(parsed);
  }

  Widget _buildStats(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _StatRow(
            label: 'Student Number',
            value: _studentNumber.isEmpty ? 'Not available' : _studentNumber,
          ),
          const Divider(height: 1),
          _StatRow(
            label: 'Total XP',
            value: '$_totalXp',
          ),
          const Divider(height: 1),
          _StatRow(
            label: 'Total Questions',
            value: '$_totalQuestions',
          ),
          const Divider(height: 1),
          _StatRow(
            label: 'Correct Answers',
            value: '$_correctAnswers',
          ),
          const Divider(height: 1),
          _StatRow(
            label: 'Accuracy',
            value: '${_accuracy.toStringAsFixed(0)}%',
          ),
          const Divider(height: 1),
          _StatRow(
            label: 'Completed Practices',
            value: '$_totalPractices',
          ),
          const Divider(height: 1),
          _StatRow(
            label: 'Current Level',
            value: '$_currentLevel',
          ),
          const Divider(height: 1),
          _StatRow(
            label: 'Badges Earned',
            value: '${_badgeSnapshot?.earnedBadges.length ?? 0}',
          ),
        ],
      ),
    );
  }
}

class _BadgeStatus extends StatelessWidget {
  const _BadgeStatus({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF6F6B68)),
            const SizedBox(width: 8),
            Flexible(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 14,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
