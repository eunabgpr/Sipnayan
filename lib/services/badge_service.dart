import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;

import '../config/aoi_config.dart';

class Badge {
  const Badge({
    required this.badgeId,
    required this.name,
    required this.description,
    required this.requiredXp,
    required this.icon,
    required this.color,
    required this.displayOrder,
    required this.earned,
    this.earnedAt,
  });

  final int badgeId;
  final String name;
  final String description;
  final int requiredXp;
  final String icon;
  final String color;
  final int displayOrder;
  final bool earned;
  final DateTime? earnedAt;

  String get displayName {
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
    final index = displayOrder - 1;
    return index >= 0 && index < names.length ? names[index] : name;
  }

  int get effectiveRequiredXp {
    if (requiredXp > 0) return requiredXp;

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

    final index = displayOrder - 1;
    return index >= 0 && index < thresholds.length ? thresholds[index] : 0;
  }

  factory Badge.fromJson(Map<String, dynamic> json) {
    return Badge(
      badgeId: _toInt(json['badge_id']),
      name: json['name']?.toString() ?? 'Badge',
      description: json['description']?.toString() ?? '',
      requiredXp: _toInt(json['required_xp']),
      icon: json['icon']?.toString() ?? 'military_tech',
      color: json['color']?.toString() ?? '#245E68',
      displayOrder: _toInt(json['display_order']),
      earned: json['earned'] == true || json['earned']?.toString() == '1',
      earnedAt: _toDate(json['earned_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'badge_id': badgeId,
      'name': name,
      'description': description,
      'required_xp': requiredXp,
      'icon': icon,
      'color': color,
      'display_order': displayOrder,
      'earned': earned,
      'earned_at': earnedAt?.toIso8601String(),
    };
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _toDate(dynamic value) {
    if (value is DateTime) return value;
    return DateTime.tryParse(value?.toString() ?? '');
  }
}

class BadgeSnapshot {
  const BadgeSnapshot({
    required this.studentId,
    required this.totalXp,
    required this.badges,
    required this.isOffline,
  });

  final int studentId;
  final int totalXp;
  final List<Badge> badges;
  final bool isOffline;

  List<Badge> get earnedBadges =>
      badges.where((badge) => badge.earned).toList();

  List<Badge> get lockedBadges =>
      badges.where((badge) => !badge.earned).toList();

  Badge? get currentBadge => earnedBadges.isEmpty ? null : earnedBadges.last;

  Badge? get nextBadge => lockedBadges.isEmpty ? null : lockedBadges.first;

  int get xpNeededForNextBadge => nextBadge == null
      ? 0
      : (nextBadge!.effectiveRequiredXp - totalXp)
          .clamp(0, nextBadge!.effectiveRequiredXp);

  factory BadgeSnapshot.fromJson(
    Map<String, dynamic> json, {
    bool isOffline = false,
  }) {
    final earned = _badgesFromJson(json['earned_badges'], true);
    final locked = _badgesFromJson(json['locked_badges'], false);

    return BadgeSnapshot(
      studentId: _toInt(json['student_id']),
      totalXp: _toInt(json['total_xp']),
      badges: [...earned, ...locked]
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder)),
      isOffline: isOffline,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'student_id': studentId,
      'total_xp': totalXp,
      'earned_badges': earnedBadges.map((badge) => badge.toJson()).toList(),
      'locked_badges': lockedBadges.map((badge) => badge.toJson()).toList(),
    };
  }

  static List<Badge> _badgesFromJson(dynamic value, bool earned) {
    if (value is! List) return [];

    return value.whereType<Map>().map((item) {
      final json = Map<String, dynamic>.from(item);
      return Badge.fromJson({...json, 'earned': earned});
    }).toList();
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class BadgeFetchResult {
  const BadgeFetchResult({
    required this.snapshot,
    required this.newlyEarned,
  });

  final BadgeSnapshot snapshot;
  final List<Badge> newlyEarned;
}

class BadgeService {
  BadgeService._();

  static final BadgeService instance = BadgeService._();
  static const String _boxName = 'student_badges';

  Future<void> initialize() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox<dynamic>(_boxName);
    }
  }

  Box<dynamic> get _box => Hive.box<dynamic>(_boxName);

  Future<BadgeFetchResult> synchronize({
    required int studentId,
    required String token,
  }) async {
    final cached = cachedSnapshot(studentId);

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/students/$studentId/badges'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        var message =
            'Badge service is unavailable (HTTP ${response.statusCode}).';

        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody['message'] != null) {
            message = errorBody['message'].toString();
            if (errorBody['error'] != null) {
              message = '$message (${errorBody['error']})';
            }
          }
        } catch (_) {
          // The server may return an HTML error page for an unavailable route.
        }

        throw Exception(message);
      }

      final body = jsonDecode(response.body);

      if (body is! Map) {
        throw Exception('Invalid badge response.');
      }

      final snapshot = BadgeSnapshot.fromJson(
        Map<String, dynamic>.from(body),
      );

      final normalizedSnapshot = _isCurrentBadgeDefinition(snapshot)
          ? snapshot
          : _buildCanonicalSnapshot(snapshot);
      final previousIds =
          cached?.earnedBadges.map((badge) => badge.badgeId).toSet() ?? {};
      final newlyEarned = cached == null
          ? const <Badge>[]
          : normalizedSnapshot.earnedBadges
              .where((badge) => !previousIds.contains(badge.badgeId))
              .toList();

      await _box.put(studentId, normalizedSnapshot.toJson());

      return BadgeFetchResult(
        snapshot: BadgeSnapshot(
          studentId: normalizedSnapshot.studentId,
          totalXp: normalizedSnapshot.totalXp,
          badges: normalizedSnapshot.badges,
          isOffline: false,
        ),
        newlyEarned: newlyEarned,
      );
    } catch (_) {
      if (cached != null) {
        return BadgeFetchResult(
          snapshot: BadgeSnapshot(
            studentId: cached.studentId,
            totalXp: cached.totalXp,
            badges: cached.badges,
            isOffline: true,
          ),
          newlyEarned: const [],
        );
      }

      rethrow;
    }
  }

  BadgeSnapshot? cachedSnapshot(int studentId) {
    final raw = _box.get(studentId);
    if (raw is! Map) return null;

    return BadgeSnapshot.fromJson(
      Map<String, dynamic>.from(raw),
      isOffline: true,
    );
  }

  bool _isCurrentBadgeDefinition(BadgeSnapshot snapshot) {
    const requiredXp = [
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

    final actual = snapshot.badges.map((badge) => badge.requiredXp).toList()
      ..sort();

    final orders = snapshot.badges.map((badge) => badge.displayOrder).toSet();
    return snapshot.badges.length == requiredXp.length &&
        orders.length == requiredXp.length &&
        snapshot.badges.every(
          (badge) => badge.displayOrder >= 1 && badge.displayOrder <= 20,
        ) &&
        actual.length == requiredXp.length &&
        snapshot.badges
            .map((badge) => badge.effectiveRequiredXp)
            .toList()
            .every((value) => requiredXp.contains(value));
  }

  BadgeSnapshot _buildCanonicalSnapshot(BadgeSnapshot source) {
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
    final sourceByOrder = {
      for (final badge in source.badges) badge.displayOrder: badge,
    };

    return BadgeSnapshot(
      studentId: source.studentId,
      totalXp: source.totalXp,
      isOffline: source.isOffline,
      badges: [
        for (var index = 0; index < thresholds.length; index++)
          Badge(
            badgeId: sourceByOrder[index + 1]?.badgeId ?? index + 1,
            name: names[index],
            description: sourceByOrder[index + 1]?.description ??
                'Reach ${thresholds[index]} XP to earn this badge.',
            requiredXp: thresholds[index],
            icon: icons[index],
            color: colors[index],
            displayOrder: index + 1,
            earned: source.totalXp >= thresholds[index],
            earnedAt: source.totalXp >= thresholds[index]
                ? sourceByOrder[index + 1]?.earnedAt
                : null,
          ),
      ],
    );
  }
}
