import 'package:flutter/material.dart';

class TeacherDashboard extends StatelessWidget {
  final String teacherName;
  final String className;

  const TeacherDashboard({
    super.key,
    this.teacherName = 'Teacher',
    this.className = 'No assigned class',
  });

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be added next.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              _showComingSoon(context, 'Notifications');
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeHeader(
                    context,
                    primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Class Overview',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 700;

                      return GridView.count(
                        crossAxisCount: isWide ? 4 : 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: isWide ? 1.25 : 1.15,
                        children: const [
                          DashboardStatCard(
                            title: 'Total Students',
                            value: '32',
                            icon: Icons.people_outline,
                          ),
                          DashboardStatCard(
                            title: 'Active Questions',
                            value: '145',
                            icon: Icons.quiz_outlined,
                          ),
                          DashboardStatCard(
                            title: 'Quiz Attempts',
                            value: '286',
                            icon: Icons.assignment_turned_in_outlined,
                          ),
                          DashboardStatCard(
                            title: 'Class Average',
                            value: '78%',
                            icon: Icons.trending_up,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Quick Actions',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 700;

                      return GridView.count(
                        crossAxisCount: isWide ? 4 : 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: isWide ? 1.15 : 1,
                        children: [
                          DashboardActionCard(
                            title: 'Manage Questions',
                            subtitle: 'Add, edit, and deactivate questions',
                            icon: Icons.question_answer_outlined,
                            onTap: () {
                              _showComingSoon(
                                context,
                                'Question management',
                              );
                            },
                          ),
                          DashboardActionCard(
                            title: 'Student Progress',
                            subtitle: 'View student scores and activity',
                            icon: Icons.bar_chart_outlined,
                            onTap: () {
                              _showComingSoon(
                                context,
                                'Student progress',
                              );
                            },
                          ),
                          DashboardActionCard(
                            title: 'Manage Quizzes',
                            subtitle: 'Create and review quizzes',
                            icon: Icons.edit_note_outlined,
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
                  ),
                  const SizedBox(height: 28),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 750) {
                        return const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: RecentActivitySection(),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: NeedsAttentionSection(),
                            ),
                          ],
                        );
                      }

                      return const Column(
                        children: [
                          RecentActivitySection(),
                          SizedBox(height: 16),
                          NeedsAttentionSection(),
                        ],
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

  Widget _buildWelcomeHeader(
    BuildContext context,
    Color primary,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primary,
            primary.withOpacity(0.75),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white24,
            child: Icon(
              Icons.school,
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
                  'Welcome, $teacherName!',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  className,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white70,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor: primary.withOpacity(0.12),
              child: Icon(
                icon,
                color: primary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class DashboardActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const DashboardActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 38,
                color: primary,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecentActivitySection extends StatelessWidget {
  const RecentActivitySection({super.key});

  @override
  Widget build(BuildContext context) {
    return DashboardSectionCard(
      title: 'Recent Activity',
      child: Column(
        children: const [
          ActivityItem(
            icon: Icons.check_circle_outline,
            title: 'Juan completed Fractions – Easy',
            subtitle: '5 minutes ago',
          ),
          Divider(),
          ActivityItem(
            icon: Icons.emoji_events_outlined,
            title: 'Maria earned a new badge',
            subtitle: '20 minutes ago',
          ),
          Divider(),
          ActivityItem(
            icon: Icons.quiz_outlined,
            title: 'Pedro scored 8/10 in Basic Operations',
            subtitle: '1 hour ago',
          ),
        ],
      ),
    );
  }
}

class NeedsAttentionSection extends StatelessWidget {
  const NeedsAttentionSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const DashboardSectionCard(
      title: 'Needs Attention',
      child: Column(
        children: [
          AttentionItem(
            studentName: 'Juan Dela Cruz',
            description: 'Average score: 42%',
          ),
          Divider(),
          AttentionItem(
            studentName: 'Maria Santos',
            description: 'No activity for 7 days',
          ),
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
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class ActivityItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const ActivityItem({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: primary.withOpacity(0.12),
        child: Icon(
          icon,
          color: primary,
        ),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
    );
  }
}

class AttentionItem extends StatelessWidget {
  final String studentName;
  final String description;

  const AttentionItem({
    super.key,
    required this.studentName,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(
        child: Icon(Icons.person_outline),
      ),
      title: Text(
        studentName,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(description),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}
