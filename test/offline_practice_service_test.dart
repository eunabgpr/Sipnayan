import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:http/http.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sipnayan/services/offline_practice_service.dart';

class _FakeClient extends BaseClient {
  _FakeClient(this.responses);

  final List<Response> responses;
  int calls = 0;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    calls += 1;
    final response = responses.removeAt(0);
    return StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
    );
  }
}

void main() {
  late OfflinePracticeService service;

  setUpAll(() async {
    Hive.init('test_hive');
    service = OfflinePracticeService.instance;
    await service.initialize();
  });

  setUp(() async {
    await Hive.box<dynamic>('offline_practice_sessions').clear();
    await Hive.box<dynamic>('offline_practice_queue').clear();
  });

  tearDownAll(() async {
    await Hive.close();
  });

  test('persists unfinished answers by student and practice dimensions',
      () async {
    await service.cacheSession(
      studentId: 11,
      subject: 'Arithmetic',
      topic: 'Fractions',
      difficulty: 'Easy',
      serverSessionId: 501,
      questions: [
        {'id': 1, 'correct_option': 'A'},
      ],
    );

    await service.saveAnswers(
      studentId: 11,
      subject: 'Arithmetic',
      topic: 'Fractions',
      difficulty: 'Easy',
      answers: [
        {'question_id': 1, 'selected_option': 'A'},
      ],
    );

    final saved = service.unfinishedSession(
      studentId: 11,
      subject: 'Arithmetic',
      topic: 'Fractions',
      difficulty: 'Easy',
    );

    expect(saved?['serverSessionId'], 501);
    expect((saved?['answers'] as List).single['selected_option'], 'A');
    expect(
      service.unfinishedSession(
        studentId: 12,
        subject: 'Arithmetic',
        topic: 'Fractions',
        difficulty: 'Easy',
      ),
      isNull,
    );
  });

  test('does not upload another student queue record', () async {
    await _queue(service, studentId: 11, sessionId: 601);
    await _queue(service, studentId: 12, sessionId: 602);
    final client = _FakeClient([_success(601)]);

    await service.synchronize(
        studentId: 11, token: 'student-11', client: client);

    expect(client.calls, 1);
    expect(service.pendingForStudent(11), isEmpty);
    expect(service.pendingForStudent(12), hasLength(1));
  });

  test('retains a failed attempt and increments retry count', () async {
    await _queue(service, studentId: 11, sessionId: 603);
    final client = _FakeClient([Response('{}', 503)]);

    await service.synchronize(
        studentId: 11, token: 'student-11', client: client);

    final pending = service.pendingForStudent(11).single;
    expect(pending['retryCount'], 1);
    expect(pending['syncStatus'], 'pending');
  });

  test('prevents duplicate queue records and accepts validated 409', () async {
    await _queue(service, studentId: 11, sessionId: 604);
    await _queue(service, studentId: 11, sessionId: 604);
    final client = _FakeClient([
      Response(
        jsonEncode({
          'session_id': 604,
          'score': 1,
          'total_questions': 1,
          'xp_earned': 1,
        }),
        409,
      ),
    ]);

    await service.synchronize(
        studentId: 11, token: 'student-11', client: client);

    expect(client.calls, 1);
    expect(service.pendingForStudent(11), isEmpty);
  });
}

Future<void> _queue(
  OfflinePracticeService service, {
  required int studentId,
  required int sessionId,
}) {
  return service.queueCompletedSession(
    studentId: studentId,
    serverSessionId: sessionId,
    answers: [
      {'question_id': 1, 'selected_option': 'A'},
    ],
    score: 1,
    totalQuestions: 1,
    xpEarned: 1,
  );
}

Response _success(int sessionId) {
  return Response(
    jsonEncode({
      'session_id': sessionId,
      'score': 1,
      'total_questions': 1,
      'xp_earned': 1,
    }),
    201,
  );
}
