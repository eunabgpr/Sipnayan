import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'question_details_screen.dart';
import 'question_form_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Color(0xFFFFFFFF);
const Color _primary = Color(0xFF245E68);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);
const Color _softPrimary = Color(0xFFDCEBED);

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
          title: const Text('Delete Practice Question'),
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
        'Practice question ID is missing.',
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
          data['message']?.toString() ??
              'Practice question deleted successfully.',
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
      _showMessage('Practice question created successfully.');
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
      backgroundColor: _background,
      body: Stack(
        children: [
          SafeArea(
            child: RefreshIndicator(
              color: _primary,
              onRefresh: _fetchQuestions,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: _buildContent(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isDeleting)
            const ColoredBox(
              color: Color(0x55000000),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isDeleting ? null : _openCreateQuestion,
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        tooltip: 'Add practice question',
        icon: const Icon(Icons.add),
        label: const Text('Add Question'),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Practice Questions',
                    style: TextStyle(
                      color: _text,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Create and manage questions used in student practice activities.',
                    style: TextStyle(color: _muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconButton.filledTonal(
              onPressed: _isLoading ? null : _fetchQuestions,
              tooltip: 'Refresh practice questions',
              style: IconButton.styleFrom(
                backgroundColor: _softPrimary,
                foregroundColor: _primary,
              ),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildQuestionContent(),
      ],
    );
  }

  Widget _buildQuestionContent() {
    if (_isLoading) {
      return const SizedBox(
        height: 420,
        child: Center(
          child: CircularProgressIndicator(color: _primary),
        ),
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Color(0xFFB42335),
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted),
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
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        child: const Column(
          children: [
            Icon(Icons.quiz_outlined, size: 58, color: _muted),
            SizedBox(height: 16),
            Text(
              'No practice questions yet',
              style: TextStyle(
                color: _text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 7),
            Text(
              'Tap Add Question to create the first one.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted),
            ),
          ],
        ),
      );
    }

    final validQuestions = _questions.whereType<Map>().toList();

    return Column(
      children: validQuestions.map((item) {
        final question = Map<String, dynamic>.from(item);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: _surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
              side: const BorderSide(color: _border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () async {
                await _openQuestionDetails(question);
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: _softPrimary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.calculate_outlined,
                        color: _primary,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            question['question_text']?.toString() ??
                                'Untitled question',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _text,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${question['subject'] ?? 'No subject'} • '
                            '${question['topic'] ?? 'No topic'} • '
                            '${question['difficulty'] ?? 'No difficulty'}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Practice question options',
                      color: _surface,
                      onSelected: (value) async {
                        if (value == 'view') {
                          await _openQuestionDetails(question);
                        } else if (value == 'delete') {
                          await _deleteQuestion(question);
                        }
                      },
                      itemBuilder: (context) => const [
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
                              Icon(Icons.delete_outline, color: Colors.red),
                              SizedBox(width: 12),
                              Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
