import 'dart:convert';

import 'package:http/http.dart' as http;

class AssignmentApi {
  AssignmentApi(this.token);

  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  final String token;

  Map<String, String> get headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> getTeacherAssignments({int? classId}) async {
    final uri = Uri.parse('$baseUrl/api/assignments/teacher').replace(
      queryParameters: classId == null ? null : {'class_id': '$classId'},
    );
    return _request(http.get(uri, headers: headers));
  }

  Future<Map<String, dynamic>> getTeacherAssignment(int assignmentId) {
    return _request(http.get(
      Uri.parse('$baseUrl/api/assignments/teacher/$assignmentId'),
      headers: headers,
    ));
  }

  Future<Map<String, dynamic>> createAssignment(
    Map<String, dynamic> body,
  ) {
    return _request(http.post(
      Uri.parse('$baseUrl/api/assignments/teacher'),
      headers: headers,
      body: jsonEncode(body),
    ));
  }

  Future<Map<String, dynamic>> updateAssignment(
    int assignmentId,
    Map<String, dynamic> body,
  ) {
    return _request(http.put(
      Uri.parse('$baseUrl/api/assignments/teacher/$assignmentId'),
      headers: headers,
      body: jsonEncode(body),
    ));
  }

  Future<Map<String, dynamic>> updateStatus(
    int assignmentId,
    String status,
  ) {
    return _request(http.patch(
      Uri.parse('$baseUrl/api/assignments/teacher/$assignmentId/status'),
      headers: headers,
      body: jsonEncode({'status': status}),
    ));
  }

  Future<Map<String, dynamic>> deleteAssignment(int assignmentId) {
    return _request(http.delete(
      Uri.parse('$baseUrl/api/assignments/teacher/$assignmentId'),
      headers: headers,
    ));
  }

  Future<Map<String, dynamic>> getSubmissions(int assignmentId) {
    return _request(http.get(
      Uri.parse(
        '$baseUrl/api/assignments/teacher/$assignmentId/submissions',
      ),
      headers: headers,
    ));
  }

  Future<Map<String, dynamic>> _request(Future<http.Response> request) async {
    final response = await request;
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AssignmentApiException(
        decoded['message']?.toString() ?? 'Request failed.',
      );
    }
    return decoded;
  }
}

class AssignmentApiException implements Exception {
  const AssignmentApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
