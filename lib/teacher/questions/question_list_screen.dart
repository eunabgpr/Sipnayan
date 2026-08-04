import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'question_details_screen.dart';
import 'question_form_screen.dart';

class QuestionListScreen extends StatefulWidget {
  final String token;
  final int? classId;

  const QuestionListScreen({
    super.key,
    required this.token,
    this.classId,
  });

  @override
  State<QuestionListScreen> createState() => _QuestionListScreenState();
}

class _QuestionListScreenState extends State<QuestionListScreen> {
  // Flutter Web:
  final String baseUrl = 'https://sipnayan-backend-production.up.railway.app';

  // Android Emulator:
  // final String baseUrl = 'http://10.0.2.2:3000';

  bool _isLoading = true;
  bool _isDeleting = false;

  String? _errorMessage;
  List<dynamic> _questions = [];

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.body.trim().isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      return {};
    } catch (error) {
      debugPrint('JSON decode error: $error');
      return {};
    }
  }

  int? _getQuestionId(Map<String, dynamic> question) {
    final dynamic rawId = question['id'] ?? question['question_id'];

    if (rawId is int) {
      return rawId;
    }

    return int.tryParse(rawId?.toString() ?? '');
  }

  Future<void> _fetchQuestions() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/api/practice-questions',
      ).replace(
        queryParameters: widget.classId != null
            ? {
                'class_id': widget.classId.toString(),
              }
            : null,
      );

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = _decodeResponse(response);

      if (!mounted) return;

      if (response.statusCode == 200) {
        final dynamic questionsData = data['questions'];

        setState(() {
          _questions = questionsData is List ? questionsData : [];
        });
      } else {
        setState(() {
          _errorMessage =
              data['message']?.toString() ?? 'Failed to retrieve questions.';
        });
      }
    } catch (error) {
      debugPrint('Fetch questions error: $error');

      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not connect to the server.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<bool> _showDeleteConfirmation(
    Map<String, dynamic> question,
  ) async {
    final questionText =
        question['question_text']?.toString() ?? 'this question';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Question'),
          content: Text(
            'Are you sure you want to delete:\n\n"$questionText"?\n\n'
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    return confirmed ?? false;
  }

  Future<void> _deleteQuestion(
    Map<String, dynamic> question,
  ) async {
    if (_isDeleting) return;

    final questionId = _getQuestionId(question);

    if (questionId == null) {
      _showMessage(
        'Question ID is missing.',
        isError: true,
      );
      return;
    }

    final confirmed = await _showDeleteConfirmation(question);

    if (!confirmed || !mounted) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final response = await http.delete(
        Uri.parse(
          '$baseUrl/api/practice-questions/$questionId',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = _decodeResponse(response);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 204) {
        setState(() {
          _questions.removeWhere((item) {
            if (item is! Map) return false;

            final mappedItem = Map<String, dynamic>.from(item);
            return _getQuestionId(mappedItem) == questionId;
          });
        });

        _showMessage(
          data['message']?.toString() ?? 'Question deleted successfully.',
        );

        await _fetchQuestions();
      } else {
        _showMessage(
          data['message']?.toString() ?? 'Failed to delete question.',
          isError: true,
        );
      }
    } catch (error) {
      debugPrint('Delete question error: $error');

      if (!mounted) return;

      _showMessage(
        'Could not connect to the server.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : null,
        ),
      );
  }

  Future<void> _openCreateQuestion() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionFormScreen(
          token: widget.token,
          classId: widget.classId,
        ),
      ),
    );

    if (created == true && mounted) {
      _showMessage('Question created successfully.');
      await _fetchQuestions();
    }
  }

  Future<void> _openQuestionDetails(
    Map<String, dynamic> question,
  ) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionDetailsScreen(
          question: question,
          token: widget.token,
          classId: widget.classId,
        ),
      ),
    );

    if (changed == true && mounted) {
      await _fetchQuestions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Questions'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _fetchQuestions,
            tooltip: 'Refresh questions',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBody(),
          if (_isDeleting)
            const ColoredBox(
              color: Color(0x55000000),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isDeleting ? null : _openCreateQuestion,
        tooltip: 'Add question',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _fetchQuestions,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_questions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchQuestions,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 180),
            Icon(
              Icons.quiz_outlined,
              size: 64,
            ),
            SizedBox(height: 16),
            Text(
              'No questions found.\nTap the + button to add one.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchQuestions,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _questions.length,
        itemBuilder: (context, index) {
          final item = _questions[index];

          if (item is! Map) {
            return const SizedBox.shrink();
          }

          final question = Map<String, dynamic>.from(item);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.question_mark),
              ),
              title: Text(
                question['question_text']?.toString() ?? 'Untitled question',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${question['subject'] ?? 'No subject'} • '
                  '${question['topic'] ?? 'No topic'} • '
                  '${question['difficulty'] ?? 'No difficulty'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              trailing: PopupMenuButton<String>(
                tooltip: 'Question options',
                onSelected: (value) async {
                  switch (value) {
                    case 'view':
                      await _openQuestionDetails(question);
                      break;

                    case 'delete':
                      await _deleteQuestion(question);
                      break;
                  }
                },
                itemBuilder: (context) {
                  return const [
                    PopupMenuItem(
                      value: 'view',
                      child: Row(
                        children: [
                          Icon(Icons.visibility_outlined),
                          SizedBox(width: 12),
                          Text('View or Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Delete',
                            style: TextStyle(
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ];
                },
              ),
              onTap: () async {
                await _openQuestionDetails(question);
              },
            ),
          );
        },
      ),
    );
  }
}
