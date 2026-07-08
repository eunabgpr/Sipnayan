import 'package:flutter/material.dart';
import 'learn.dart';
import 'quizzes.dart';
import 'progress.dart';

// Rank system - from lowest to highest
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
  final int level; // 1-5 (I-V)

  String get _levelRoman {
    const romans = ['I', 'II', 'III', 'IV', 'V'];
    return romans[(level - 1).clamp(0, 4)];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tier.backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: tier.color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.arrow_upward_rounded,
            size: 12,
            color: tier.color,
          ),
          const SizedBox(width: 4),
          Text(
            '${tier.displayName} $_levelRoman',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: tier.color,
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          const _BackgroundGlow(),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Header(colorScheme: colorScheme, theme: theme),
                            const SizedBox(height: 18),
                            const _XpCard(),
                            const SizedBox(height: 16),
                            const _StatsRow(),
                            const SizedBox(height: 16),
                            const _DailyChallengeCard(),
                            const SizedBox(height: 14),
                            _TipBanner(colorScheme: colorScheme),
                            const SizedBox(height: 18),
                            const _LeaderboardSection(),
                            const SizedBox(height: 18),
                            Text('Quick Practice',
                                style: theme.textTheme.headlineMedium),
                            const SizedBox(height: 12),
                            const _QuickPracticeGrid(),
                            const SizedBox(height: 18),
                            const SizedBox(height: 110),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        selectedIndex: selectedIndex,
        onChanged: (value) {
          if (value == 1) {
            // Navigate to Learn screen
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const LearnScreen()),
            );
          } else if (value == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const QuizzesScreen()),
            );
          } else if (value == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProgressScreen()),
            );
          } else {
            setState(() => selectedIndex = value);
          }
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.colorScheme, required this.theme});

  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kumusta,',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary.withOpacity(0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text('Alice', style: theme.textTheme.headlineLarge),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: colorScheme.primary.withOpacity(0.25),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Text(
            'Lv.1',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _XpCard extends StatelessWidget {
  const _XpCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProgressScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colorScheme.primary, const Color(0xFF5B21B6)],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withOpacity(0.25),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total XP',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white.withOpacity(0.82),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '0',
                        style: theme.textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 42,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFA726), Color(0xFFFF5A5F)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          color: Colors.white, size: 28),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '1',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontSize: 26,
                            ),
                          ),
                          Text(
                            'day streak',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: 0.0,
                minHeight: 8,
                backgroundColor: Colors.white.withOpacity(0.25),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '100 XP to Lv.2',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.86),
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
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _StatCard(
            icon: Icons.check_circle_rounded,
            iconColor: Color(0xFF10B981),
            iconBg: Color(0xFFE7F8F0),
            value: '0',
            label: 'Correct',
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.bar_chart_rounded,
            iconColor: Color(0xFF8B5CF6),
            iconBg: Color(0xFFF1EAFE),
            value: '0%',
            label: 'Accuracy',
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.emoji_events_rounded,
            iconColor: Color(0xFFF59E0B),
            iconBg: Color(0xFFFFF3D8),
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
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCD5FF)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 12),
          Text(value, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFB300), Color(0xFFEF4444)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(Icons.flash_on_rounded, color: Colors.white, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Challenge',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Complete today's challenge for +50 XP",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.95),
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: Colors.white, size: 28),
        ],
      ),
    );
  }
}

class _TipBanner extends StatelessWidget {
  const _TipBanner({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7CFFF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_rounded, color: colorScheme.secondary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your streak keeps growing as long as you practice daily.',
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardSection extends StatelessWidget {
  const _LeaderboardSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDCD5FF)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today\'s Leaderboard',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Expanded(
                child: _LeaderboardPodiumEntry(
                  rank: '2nd',
                  name: 'Brent',
                  xp: '17200 XP',
                  circleLabel: 'B',
                  circleColor: Color(0xFF94A3B8),
                  podiumColor: Color(0xFFE7EDF6),
                  heightFactor: 0.82,
                  rankTier: RankTier.grandmaster,
                  rankLevel: 3,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _LeaderboardPodiumEntry(
                  rank: '1st',
                  name: 'Aiko',
                  xp: '38500 XP',
                  circleLabel: 'A',
                  circleColor: Color(0xFFFF7A18),
                  podiumColor: Color(0xFFFBE7C8),
                  crown: true,
                  heightFactor: 1.0,
                  rankTier: RankTier.legend,
                  rankLevel: 1,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _LeaderboardPodiumEntry(
                  rank: '3rd',
                  name: 'Carla',
                  xp: '5800 XP',
                  circleLabel: 'C',
                  circleColor: Color(0xFFC77D30),
                  podiumColor: Color(0xFFF5E7D7),
                  heightFactor: 0.76,
                  rankTier: RankTier.master,
                  rankLevel: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _LeaderboardRow(
            position: '4',
            badge: 'D',
            badgeColor: Color(0xFFFFD59E),
            name: 'Diego',
            xp: '2600 XP',
            rankTier: RankTier.pro,
            rankLevel: 3,
          ),
          const _DividerLine(),
          const _LeaderboardRow(
            position: '5',
            badge: 'E',
            badgeColor: Color(0xFFE1D5FF),
            name: 'Ella',
            xp: '650 XP',
            rankTier: RankTier.elite,
            rankLevel: 1,
          ),
        ],
      ),
    );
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
    required this.position,
    required this.badge,
    required this.badgeColor,
    required this.name,
    required this.xp,
    required this.rankTier,
    required this.rankLevel,
  });

  final String position;
  final String badge;
  final Color badgeColor;
  final String name;
  final String xp;
  final RankTier rankTier;
  final int rankLevel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            child: Text(
              position,
              style: theme.textTheme.titleMedium?.copyWith(
                color: const Color(0xFF7D6CFF),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                badge,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: const Color(0xFF7D3A00),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                _RankBadge(tier: rankTier, level: rankLevel),
              ],
            ),
          ),
          Text(
            xp,
            style: theme.textTheme.titleMedium?.copyWith(
              color: const Color(0xFF7D6CFF),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 400 ? 2 : 1;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: columns == 1 ? 2.8 : 1.45,
          children: const [
            _PracticeTile(
              icon: Icons.calculate_rounded,
              iconColor: Color(0xFFF59E0B),
              iconBg: Color(0xFFFFF2D9),
              title: 'Arithmetic',
              subtitle: 'Addition & subtraction',
            ),
            _PracticeTile(
              icon: Icons.auto_graph_rounded,
              iconColor: Color(0xFF3B82F6),
              iconBg: Color(0xFFE7F0FF),
              title: 'Geometry',
              subtitle: 'Shapes & angles',
            ),
            _PracticeTile(
              icon: Icons.functions_rounded,
              iconColor: Color(0xFF8B5CF6),
              iconBg: Color(0xFFF1EAFE),
              title: 'Algebra',
              subtitle: 'Expressions & equations',
            ),
            _PracticeTile(
              icon: Icons.insert_chart_rounded,
              iconColor: Color(0xFF10B981),
              iconBg: Color(0xFFE7F8F0),
              title: 'Data',
              subtitle: 'Graphs & patterns',
            ),
          ],
        );
      },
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
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCD5FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 10),
          Text(title,
              style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 3),
          Text(subtitle,
              style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        ],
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
    return InkResponse(
      onTap: onTap,
      radius: 30,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: selected ? selectedColor : const Color(0xFF887FAD)),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: selected ? selectedColor : const Color(0xFF887FAD),
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
          ),
        ],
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
