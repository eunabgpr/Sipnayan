import 'dart:async';
import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;

import '../config/aoi_config.dart';

class PracticeSubmissionResult {
  const PracticeSubmissionResult({
    required this.sessionId,
    required this.score,
    required this.totalQuestions,
    required this.xpEarned,
    required this.pending,
    this.requiresOnlineLogin = false,
  });

  final int sessionId;
  final int score;
  final int totalQuestions;
  final int xpEarned;
  final bool pending;
  final bool requiresOnlineLogin;
}

class OfflinePracticeService {
  OfflinePracticeService._();

  static final OfflinePracticeService instance = OfflinePracticeService._();

  static const String _sessionsBoxName = 'offline_practice_sessions';
  static const String _queueBoxName = 'offline_practice_queue';
  static const String _reviewersBoxName = 'offline_reviewers';

  bool _syncInProgress = false;
  bool requiresOnlineLogin = false;

  Future<void> initialize() async {
    if (!Hive.isBoxOpen(_sessionsBoxName)) {
      await Hive.openBox<dynamic>(_sessionsBoxName);
    }
    if (!Hive.isBoxOpen(_queueBoxName)) {
      await Hive.openBox<dynamic>(_queueBoxName);
    }
    if (!Hive.isBoxOpen(_reviewersBoxName)) {
      await Hive.openBox<dynamic>(_reviewersBoxName);
    }
  }

  Box<dynamic> get _sessions => Hive.box<dynamic>(_sessionsBoxName);
  Box<dynamic> get _queue => Hive.box<dynamic>(_queueBoxName);
  Box<dynamic> get _reviewers => Hive.box<dynamic>(_reviewersBoxName);

  String reviewerKey({
    required int studentId,
    required String subject,
    required String topic,
  }) {
    return '$studentId|$subject|$topic';
  }

  Future<void> cacheReviewers({
    required int studentId,
    required String subject,
    required String topic,
    required List<Map<String, dynamic>> reviewers,
  }) async {
    await _reviewers.put(
      reviewerKey(studentId: studentId, subject: subject, topic: topic),
      reviewers.map((reviewer) => Map<String, dynamic>.from(reviewer)).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> downloadReviewerImages(
    List<Map<String, dynamic>> reviewers,
  ) async {
    final client = http.Client();
    try {
      final result = <Map<String, dynamic>>[];

      for (final reviewer in reviewers) {
        final copy = Map<String, dynamic>.from(reviewer);
        final rawImages = copy['images'];

        if (rawImages is List) {
          final images = <Map<String, dynamic>>[];
          for (final rawImage in rawImages) {
            if (rawImage is! Map) continue;

            final image = Map<String, dynamic>.from(rawImage);
            final path = image['image_url']?.toString() ?? '';
            if (path.isNotEmpty) {
              try {
                final url = path.startsWith('http://') ||
                        path.startsWith('https://')
                    ? path
                    : '${ApiConfig.baseUrl}${path.startsWith('/') ? path : '/$path'}';
                final response = await client
                    .get(Uri.parse(url))
                    .timeout(const Duration(seconds: 20));
                if (response.statusCode == 200) {
                  image['offline_image_base64'] =
                      base64Encode(response.bodyBytes);
                }
              } catch (_) {
                // Keep the online URL when an image cannot be downloaded.
              }
            }
            images.add(image);
          }
          copy['images'] = images;
        }

        result.add(copy);
      }

      return result;
    } finally {
      client.close();
    }
  }

  List<Map<String, dynamic>>? cachedReviewers({
    required int studentId,
    required String subject,
    required String topic,
  }) {
    final raw = _reviewers.get(
      reviewerKey(studentId: studentId, subject: subject, topic: topic),
    );
    if (raw is! List) {
      return null;
    }

    return raw
        .whereType<Map>()
        .map((reviewer) => Map<String, dynamic>.from(reviewer))
        .toList();
  }

  String sessionKey({
    required int studentId,
    required String subject,
    required String topic,
    required String difficulty,
  }) {
    return '$studentId|$subject|$topic|$difficulty';
  }

  Future<void> cacheSession({
    required int studentId,
    required String subject,
    required String topic,
    required String difficulty,
    required int serverSessionId,
    required List<Map<String, dynamic>> questions,
  }) async {
    await _sessions.put(
      sessionKey(
        studentId: studentId,
        subject: subject,
        topic: topic,
        difficulty: difficulty,
      ),
      <String, dynamic>{
        'studentId': studentId,
        'subject': subject,
        'topic': topic,
        'difficulty': difficulty,
        'serverSessionId': serverSessionId,
        'questions': questions,
        'answers': <Map<String, dynamic>>[],
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'unfinished': true,
      },
    );
  }

  Future<void> prefetchPractice({
    required int studentId,
    required String token,
    required String subject,
    required String topic,
    required String difficulty,
  }) async {
    if (token.trim().isEmpty) return;

    final client = http.Client();
    try {
      final response = await client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/api/practice/generate'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'subject': subject,
              'topic': topic,
              'difficulty': difficulty,
            }),
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode != 200 && response.statusCode != 201) return;

      final decoded = _decode(response.body);
      if (decoded is! Map) return;

      final sessionId = _asInt(decoded['session_id']);
      final rawQuestions = decoded['questions'];
      if (sessionId == null || rawQuestions is! List || rawQuestions.isEmpty) {
        return;
      }

      final questions = rawQuestions
          .whereType<Map>()
          .map((question) => Map<String, dynamic>.from(question))
          .toList();
      if (questions.length != rawQuestions.length) return;

      await cacheSession(
        studentId: studentId,
        subject: subject,
        topic: topic,
        difficulty: difficulty,
        serverSessionId: sessionId,
        questions: questions,
      );
    } catch (_) {
      // Prefetch is opportunistic; the normal practice flow reports errors.
    } finally {
      client.close();
    }
  }

  Map<String, dynamic>? unfinishedSession({
    required int studentId,
    required String subject,
    required String topic,
    required String difficulty,
  }) {
    final raw = _sessions.get(
      sessionKey(
        studentId: studentId,
        subject: subject,
        topic: topic,
        difficulty: difficulty,
      ),
    );
    if (raw is! Map) {
      return null;
    }

    final session = Map<String, dynamic>.from(raw);
    return session['unfinished'] == true ? session : null;
  }

  Future<void> saveAnswers({
    required int studentId,
    required String subject,
    required String topic,
    required String difficulty,
    required List<Map<String, dynamic>> answers,
  }) async {
    final key = sessionKey(
      studentId: studentId,
      subject: subject,
      topic: topic,
      difficulty: difficulty,
    );
    final raw = _sessions.get(key);
    if (raw is Map) {
      final session = Map<String, dynamic>.from(raw);
      session['answers'] =
          answers.map((answer) => Map<String, dynamic>.from(answer)).toList();
      await _sessions.put(key, session);
    }
  }

  Future<void> queueCompletedSession({
    required int studentId,
    required int serverSessionId,
    required List<Map<String, dynamic>> answers,
    required int score,
    required int totalQuestions,
    required int xpEarned,
    DateTime? createdAt,
  }) async {
    final key = '$studentId|$serverSessionId';
    if (_queue.containsKey(key)) {
      return;
    }

    await _queue.put(key, <String, dynamic>{
      'studentId': studentId,
      'serverSessionId': serverSessionId,
      'answers':
          answers.map((answer) => Map<String, dynamic>.from(answer)).toList(),
      'score': score,
      'totalQuestions': totalQuestions,
      'xpEarned': xpEarned,
      'creationTime': (createdAt ?? DateTime.now().toUtc()).toIso8601String(),
      'retryCount': 0,
      'syncStatus': 'pending',
    });
    await _markCachedSessionCompleted(studentId, serverSessionId);
  }

  List<Map<String, dynamic>> pendingForStudent(int studentId) {
    return _queue.values
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .where((record) => record['studentId'] == studentId)
        .toList();
  }

  Future<PracticeSubmissionResult?> synchronize({
    required int studentId,
    required String token,
    http.Client? client,
  }) async {
    if (_syncInProgress || token.trim().isEmpty) {
      return null;
    }

    _syncInProgress = true;
    requiresOnlineLogin = false;
    final httpClient = client ?? http.Client();
    PracticeSubmissionResult? result;

    try {
      for (final record in pendingForStudent(studentId)) {
        final sessionId = _asInt(record['serverSessionId']);
        if (sessionId == null || record['studentId'] != studentId) {
          continue;
        }

        try {
          final response = await httpClient
              .post(
                Uri.parse('${ApiConfig.baseUrl}/api/practice/submit'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $token',
                },
                body: jsonEncode({
                  'session_id': sessionId,
                  'answers': record['answers'],
                }),
              )
              .timeout(const Duration(seconds: 30));

          final decoded = _decode(response.body);
          final responseSessionId =
              decoded is Map ? _asInt(decoded['session_id']) : null;
          final accepted =
              (response.statusCode == 200 || response.statusCode == 201) &&
                  responseSessionId == sessionId;
          final alreadyCompleted = response.statusCode == 409 &&
              responseSessionId == sessionId &&
              decoded is Map &&
              _asInt(decoded['score']) != null &&
              _asInt(decoded['total_questions']) != null &&
              _asInt(decoded['xp_earned']) != null;

          if (accepted || alreadyCompleted) {
            await _queue.delete('$studentId|$sessionId');
            await _removeCachedSession(studentId, sessionId);
            result = PracticeSubmissionResult(
              sessionId: sessionId,
              score: _asInt(decoded['score']) ?? record['score'] as int,
              totalQuestions: _asInt(decoded['total_questions']) ??
                  record['totalQuestions'] as int,
              xpEarned:
                  _asInt(decoded['xp_earned']) ?? record['xpEarned'] as int,
              pending: false,
            );
            continue;
          }

          await _incrementRetry(record, status: 'pending');
          if (response.statusCode == 401 || response.statusCode == 403) {
            requiresOnlineLogin = true;
            break;
          }
        } on TimeoutException {
          await _incrementRetry(record, status: 'pending');
        } catch (_) {
          await _incrementRetry(record, status: 'pending');
        }
      }
    } finally {
      _syncInProgress = false;
      if (client == null) {
        httpClient.close();
      }
    }

    return result;
  }

  Future<void> _incrementRetry(
    Map<String, dynamic> record, {
    required String status,
  }) async {
    final studentId = _asInt(record['studentId']);
    final sessionId = _asInt(record['serverSessionId']);
    if (studentId == null || sessionId == null) {
      return;
    }
    record['retryCount'] = (_asInt(record['retryCount']) ?? 0) + 1;
    record['syncStatus'] = status;
    await _queue.put('$studentId|$sessionId', record);
  }

  Future<void> _removeCachedSession(int studentId, int sessionId) async {
    for (final key in _sessions.keys.toList()) {
      final raw = _sessions.get(key);
      if (raw is Map &&
          _asInt(raw['studentId']) == studentId &&
          _asInt(raw['serverSessionId']) == sessionId) {
        await _sessions.delete(key);
      }
    }
  }

  Future<void> _markCachedSessionCompleted(
    int studentId,
    int sessionId,
  ) async {
    for (final key in _sessions.keys.toList()) {
      final raw = _sessions.get(key);
      if (raw is Map &&
          _asInt(raw['studentId']) == studentId &&
          _asInt(raw['serverSessionId']) == sessionId) {
        final session = Map<String, dynamic>.from(raw);
        session['unfinished'] = false;
        await _sessions.put(key, session);
      }
    }
  }

  dynamic _decode(String body) {
    if (body.trim().isEmpty) {
      return null;
    }
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
