import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'question_form_screen.dart';
import 'question_details_screen.dart';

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
  final String baseUrl = 'http://localhost:3000';

  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _questions = [];

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/practice/questions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          _questions = data['questions'] ?? [];
        });
      } else {
        setState(() {
          _errorMessage = data['message'] ?? 'Failed to retrieve questions.';
        });
      }
    } catch (error) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Questions'),
        actions: [
          IconButton(
            onPressed: _fetchQuestions,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => QuestionFormScreen(
                token: widget.token,
                classId: widget.classId,
              ),
            ),
          );

          if (created == true) {
            _fetchQuestions();
          }
        },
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
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchQuestions,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_questions.isEmpty) {
      return const Center(
        child: Text(
          'No questions found.\nTap the + button to add one.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchQuestions,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _questions.length,
        itemBuilder: (context, index) {
          final Map<String, dynamic> question =
              Map<String, dynamic>.from(_questions[index]);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.question_mark),
              ),
              title: Text(
                question['question_text']?.toString() ?? 'Untitled question',
              ),
              subtitle: Text(
                '${question['subject'] ?? 'No subject'} • '
                '${question['topic'] ?? 'No topic'} • '
                '${question['difficulty'] ?? 'No difficulty'}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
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

                if (changed == true) {
                  _fetchQuestions();
                }
              },
            ),
          );
        },
      ),
    );
  }
}
