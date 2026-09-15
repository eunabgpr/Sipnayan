import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../screens/login.dart';
import 'screens/teacher_assessments.dart';

const Color teacherBackground = Color(0xFFFBFAF5);
const Color teacherSurface = Color(0xFFFFFFFF);
const Color teacherBorder = Color(0xFFE6E0D5);

const Color teacherPrimary = Color(0xFF245E68);
const Color teacherSecondary = Color(0xFFF2A11F);
const Color teacherRed = Color(0xFFB42335);

const Color teacherText = Color(0xFF171717);
const Color teacherMutedText = Color(0xFF6F6B68);
const Color teacherSoftBackground = Color(0xFFF3EFE7);

class TeacherDashboard extends StatefulWidget {
  final String teacherName;
  final String className;
  final String token;
  final int? classId;

  const TeacherDashboard({
    super.key,
    required this.teacherName,
    required this.className,
    required this.token,
    this.classId,
  });

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  bool _isLoading = true;
  String? _errorMessage;

  int _totalStudents = 0;
  int _activeQuestions = 0;
  int _completedPractices = 0;
  double _classAverage = 0;

  List<_TeacherActivity> _recentActivities = [];
  List<_StudentAttention> _studentsNeedingAttention = [];

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  String get _firstName {
    final name = widget.teacherName.trim();

    if (name.isEmpty) {
      return 'Teacher';
    }

    return name.split(' ').first;
  }

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/api/teacher/dashboard',
      ).replace(
        queryParameters: {
          if (widget.classId != null) 'class_id': widget.classId.toString(),
        },
      );

      final response = await http.get(
        uri,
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
          message ?? 'Unable to load teacher dashboard.',
        );
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception('Invalid dashboard response.');
      }

      final rawDashboard = decodedBody['dashboard'] ?? decodedBody;

      if (rawDashboard is! Map) {
        throw Exception('Dashboard data is missing.');
      }

      final dashboard = Map<String, dynamic>.from(rawDashboard);

      final activities = _parseActivities(
        decodedBody['recent_activities'] ?? dashboard['recent_activities'],
      );

      final attention = _parseAttention(
        decodedBody['needs_attention'] ?? dashboard['needs_attention'],
      );

      if (!mounted) return;

      setState(() {
        _totalStudents = _toInt(
          dashboard['total_students'],
        );

        _activeQuestions = _toInt(
          dashboard['active_questions'],
        );

        _completedPractices = _toInt(
          dashboard['completed_practices'] ?? dashboard['practice_attempts'],
        );

        _classAverage = _toDouble(
          dashboard['class_average'] ?? dashboard['average_accuracy'],
        );

        _recentActivities = activities;
        _studentsNeedingAttention = attention;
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

  double _toDouble(
    dynamic value, {
    double defaultValue = 0,
  }) {
    if (value is double) return value;
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? defaultValue;
  }

  List<_TeacherActivity> _parseActivities(dynamic raw) {
    if (raw is! List) {
      return [];
    }

    return raw.whereType<Map>().map((item) {
      final data = Map<String, dynamic>.from(item);

      return _TeacherActivity(
        studentId: _toInt(data['user_id'] ?? data['student_id']),
        title: data['title']?.toString() ??
            data['full_name']?.toString() ??
            data['description']?.toString() ??
            'Student activity',
        subtitle: data['subtitle']?.toString() ??
            (data['overall_performance'] != null
                ? '${_toDouble(data['overall_performance']).toStringAsFixed(1)}% overall • ${data['support_status'] ?? 'Updated'}'
                : data['time']?.toString() ?? ''),
        icon: _activityIcon(
          data['type']?.toString() ??
              (_toInt(data['completed_quizzes']) > 0 ? 'quiz' : 'practice'),
        ),
      );
    }).toList();
  }

  List<_StudentAttention> _parseAttention(dynamic raw) {
    if (raw is! List) {
      return [];
    }

    return raw.whereType<Map>().map((item) {
      final data = Map<String, dynamic>.from(item);

      return _StudentAttention(
        studentId: _toInt(data['user_id'] ?? data['student_id']),
        studentName: data['student_name']?.toString() ??
            data['full_name']?.toString() ??
            'Student',
        description: _attentionDescription(data),
      );
    }).toList();
  }

  String _attentionDescription(Map<String, dynamic> data) {
    final weakestArea = data['weakest_area'];

    if (weakestArea is Map) {
      final area = Map<String, dynamic>.from(weakestArea);
      return '${area['subject']} • ${area['topic']} — '
          '${_toDouble(area['accuracy']).toStringAsFixed(1)}%';
    }

    if (data['overall_performance'] != null) {
      return '${_toDouble(data['overall_performance']).toStringAsFixed(1)}% overall performance';
    }

    return data['description']?.toString() ??
        data['reason']?.toString() ??
        'Review student progress';
  }

  Future<void> _openStudentAssessment(int studentId) async {
    if (studentId <= 0 || !mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentAssessmentDetails(
          token: widget.token,
          studentId: studentId,
        ),
      ),
    );
  }

  Future<void> _openClassAssessments() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeacherAssessments(
          token: widget.token,
          classId: widget.classId,
        ),
      ),
    );
  }

  IconData _activityIcon(String? type) {
    switch (type?.toLowerCase()) {
      case 'badge':
        return Icons.emoji_events_outlined;
      case 'quiz':
        return Icons.quiz_outlined;
      case 'practice':
        return Icons.check_circle_outline_rounded;
      default:
        return Icons.history_rounded;
    }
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
                  color: teacherRed,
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

  void _showComingSoon(
    BuildContext context,
    String feature,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be connected next.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: teacherBackground,
      appBar: AppBar(
        backgroundColor: teacherBackground,
        surfaceTintColor: teacherBackground,
        elevation: 0,
        title: const Text(
          'Dashboard',
          style: TextStyle(
            color: teacherText,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _fetchDashboardData,
            icon: const Icon(
              Icons.refresh_rounded,
              color: teacherPrimary,
            ),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              _showComingSoon(
                context,
                'Notifications',
              );
            },
            icon: const Icon(
              Icons.notifications_outlined,
              color: teacherPrimary,
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(
              Icons.logout_rounded,
              color: teacherRed,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const _TeacherBackgroundGlow(),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _fetchDashboardData,
              color: teacherPrimary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  18,
                  10,
                  18,
                  28,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 1000,
                    ),
                    child: _buildContent(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const SizedBox(
        height: 500,
        child: Center(
          child: CircularProgressIndicator(
            color: teacherPrimary,
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Column(
        children: [
          _buildWelcomeHeader(),
          const SizedBox(height: 24),
          _DashboardErrorState(
            message: _errorMessage!,
            onRetry: _fetchDashboardData,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildWelcomeHeader(),
        const SizedBox(height: 24),
        const _SectionTitle(
          title: 'Class Overview',
        ),
        const SizedBox(height: 12),
        _buildOverviewGrid(),
        const SizedBox(height: 28),
        const _SectionTitle(
          title: 'Quick Actions',
        ),
        const SizedBox(height: 12),
        _buildQuickActions(),
        const SizedBox(height: 28),
        _buildBottomSections(),
      ],
    );
  }

  Widget _buildWelcomeHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: teacherPrimary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, $_firstName!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.className,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;

        return GridView.count(
          crossAxisCount: isWide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: isWide ? 1.25 : 1.15,
          children: [
            DashboardStatCard(
              title: 'Total Students',
              value: '$_totalStudents',
              icon: Icons.people_outline_rounded,
              accentColor: teacherPrimary,
            ),
            DashboardStatCard(
              title: 'Active Questions',
              value: '$_activeQuestions',
              icon: Icons.quiz_outlined,
              accentColor: teacherSecondary,
            ),
            DashboardStatCard(
              title: 'Practices',
              value: '$_completedPractices',
              icon: Icons.assignment_turned_in_outlined,
              accentColor: teacherRed,
            ),
            DashboardStatCard(
              title: 'Class Average',
              value: '${_classAverage.toStringAsFixed(0)}%',
              icon: Icons.trending_up_rounded,
              accentColor: const Color(0xFF7C3AED),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;

        return GridView.count(
          crossAxisCount: isWide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: isWide ? 1.15 : 0.95,
          children: [
            DashboardActionCard(
              title: 'Manage Questions',
              subtitle: 'Add, edit, and deactivate questions',
              icon: Icons.question_answer_outlined,
              accentColor: teacherPrimary,
              onTap: () {
                _showComingSoon(
                  context,
                  'Question management navigation',
                );
              },
            ),
            DashboardActionCard(
              title: 'Student Progress',
              subtitle: 'Assess performance and support needs',
              icon: Icons.bar_chart_outlined,
              accentColor: teacherSecondary,
              onTap: _openClassAssessments,
            ),
            DashboardActionCard(
              title: 'Manage Quizzes',
              subtitle: 'Create and review quizzes',
              icon: Icons.edit_note_outlined,
              accentColor: teacherRed,
              onTap: () {
                _showComingSoon(
                  context,
                  'Quiz management',
                );
              },
            ),
            DashboardActionCard(
              title: 'Leaderboard',
              subtitle: 'View class rankings and XP',
              icon: Icons.emoji_events_outlined,
              accentColor: const Color(0xFF7C3AED),
              onTap: () {
                _showComingSoon(
                  context,
                  'Class leaderboard',
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildBottomSections() {
    final recentActivitySection = RecentActivitySection(
      activities: _recentActivities,
      onStudentTap: _openStudentAssessment,
    );

    final attentionSection = NeedsAttentionSection(
      students: _studentsNeedingAttention,
      onStudentTap: _openStudentAssessment,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 750) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: recentActivitySection,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: attentionSection,
              ),
            ],
          );
        }

        return Column(
          children: [
            recentActivitySection,
            const SizedBox(height: 16),
            attentionSection,
          ],
        );
      },
    );
  }
}

class DashboardStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: teacherSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: teacherBorder,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: teacherText,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: teacherMutedText,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const DashboardActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: teacherSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: teacherBorder,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: accentColor,
                  size: 25,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: teacherText,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: teacherMutedText,
                  fontSize: 11,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecentActivitySection extends StatelessWidget {
  final List<_TeacherActivity> activities;
  final ValueChanged<int> onStudentTap;

  const RecentActivitySection({
    super.key,
    required this.activities,
    required this.onStudentTap,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardSectionCard(
      title: 'Recent Activity',
      child: activities.isEmpty
          ? const _EmptyDashboardSection(
              icon: Icons.history_rounded,
              message: 'No recent activity yet.',
            )
          : Column(
              children: [
                for (int index = 0; index < activities.length; index++) ...[
                  ActivityItem(
                    activity: activities[index],
                    onTap: activities[index].studentId > 0
                        ? () => onStudentTap(activities[index].studentId)
                        : null,
                  ),
                  if (index < activities.length - 1) const Divider(height: 1),
                ],
              ],
            ),
    );
  }
}

class NeedsAttentionSection extends StatelessWidget {
  final List<_StudentAttention> students;
  final ValueChanged<int> onStudentTap;

  const NeedsAttentionSection({
    super.key,
    required this.students,
    required this.onStudentTap,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardSectionCard(
      title: 'Needs Attention',
      child: students.isEmpty
          ? const _EmptyDashboardSection(
              icon: Icons.task_alt_rounded,
              message: 'No students currently need attention.',
            )
          : Column(
              children: [
                for (int index = 0; index < students.length; index++) ...[
                  AttentionItem(
                    student: students[index],
                    onTap: () => onStudentTap(students[index].studentId),
                  ),
                  if (index < students.length - 1) const Divider(height: 1),
                ],
              ],
            ),
    );
  }
}

class DashboardSectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const DashboardSectionCard({
    super.key,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: teacherSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: teacherBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: teacherText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class ActivityItem extends StatelessWidget {
  final _TeacherActivity activity;
  final VoidCallback? onTap;

  const ActivityItem({
    super.key,
    required this.activity,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: teacherSoftBackground,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(
          activity.icon,
          color: teacherPrimary,
        ),
      ),
      title: Text(
        activity.title,
        style: const TextStyle(
          color: teacherText,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: activity.subtitle.isEmpty
          ? null
          : Text(
              activity.subtitle,
              style: const TextStyle(
                color: teacherMutedText,
              ),
            ),
      trailing: onTap == null
          ? null
          : const Icon(
              Icons.chevron_right_rounded,
              color: teacherMutedText,
            ),
    );
  }
}

class AttentionItem extends StatelessWidget {
  final _StudentAttention student;
  final VoidCallback onTap;

  const AttentionItem({
    super.key,
    required this.student,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: teacherRed.withOpacity(0.08),
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Icon(
          Icons.person_outline_rounded,
          color: teacherRed,
        ),
      ),
      title: Text(
        student.studentName,
        style: const TextStyle(
          color: teacherText,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        student.description,
        style: const TextStyle(
          color: teacherMutedText,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: teacherMutedText,
      ),
    );
  }
}

class _EmptyDashboardSection extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyDashboardSection({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 22,
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              icon,
              size: 34,
              color: teacherMutedText,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: teacherMutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _DashboardErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: teacherSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF0CDD2),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: teacherRed,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load dashboard',
            style: TextStyle(
              color: teacherText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: teacherMutedText,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: teacherPrimary,
            ),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: teacherText,
        fontSize: 21,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _TeacherActivity {
  final int studentId;
  final String title;
  final String subtitle;
  final IconData icon;

  const _TeacherActivity({
    required this.studentId,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _StudentAttention {
  final int studentId;
  final String studentName;
  final String description;

  const _StudentAttention({
    required this.studentId,
    required this.studentName,
    required this.description,
  });
}

class _TeacherBackgroundGlow extends StatelessWidget {
  const _TeacherBackgroundGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -80,
            left: -60,
            child: _GlowBlob(
              color: teacherPrimary.withOpacity(0.10),
              size: 190,
            ),
          ),
          Positioned(
            top: 180,
            right: -90,
            child: _GlowBlob(
              color: teacherSecondary.withOpacity(0.08),
              size: 220,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final Color color;
  final double size;

  const _GlowBlob({
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}
