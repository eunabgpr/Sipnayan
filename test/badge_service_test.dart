import 'package:flutter_test/flutter_test.dart';

import 'package:sipnayan/services/badge_service.dart';

void main() {
  final thresholds = [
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

  Map<String, dynamic> payloadFor(int totalXp) {
    final badges = [
      for (var index = 0; index < thresholds.length; index++)
        {
          'badge_id': index + 1,
          'name': 'Badge ${index + 1}',
          'description': 'Description',
          'required_xp': thresholds[index],
          'icon': 'badge_${index + 1}',
          'display_order': index + 1,
          'earned_at':
              thresholds[index] <= totalXp ? '2026-09-15T00:00:00.000Z' : null,
        },
    ];

    return {
      'student_id': 1,
      'total_xp': totalXp,
      'earned_badges':
          badges.where((badge) => badge['earned_at'] != null).toList(),
      'locked_badges':
          badges.where((badge) => badge['earned_at'] == null).toList(),
    };
  }

  test('calculates earned and locked badges at all requested XP boundaries',
      () {
    final cases = {
      0: (0, 50, 50),
      49: (0, 50, 1),
      50: (1, 100, 50),
      999: (6, 1000, 1),
      1000: (7, 1500, 500),
      19999: (19, 20000, 1),
      20000: (20, null, 0),
    };

    for (final entry in cases.entries) {
      final snapshot = BadgeSnapshot.fromJson(payloadFor(entry.key));
      final expected = entry.value;

      expect(snapshot.earnedBadges.length, expected.$1,
          reason: '${entry.key} XP');
      expect(snapshot.nextBadge?.requiredXp, expected.$2,
          reason: '${entry.key} XP');
      expect(snapshot.xpNeededForNextBadge, expected.$3,
          reason: '${entry.key} XP');
    }
  });
}
