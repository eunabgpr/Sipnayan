import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'question_form_screen.dart';

class QuestionDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> question;
  final String token;
  final int? classId;

  const QuestionDetailsScreen({
    super.key,
    required this.question,
    required this.token,
    this.classId,
  });

  @override
  State<QuestionDetailsScreen> createState() => _QuestionDetailsScreenState();
}

class _QuestionDetailsScreenState extends State<QuestionDetailsScreen> {
  final String baseUrl = 'https://sipnayan-backend-production.up.railway.app';

  bool _isDeactivating = false;

  Future<void> _deactivateQuestion() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Deactivate Question'),
          content: const Text(
            'Are you sure you want to deactivate this question?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Deactivate',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final questionId = widget.question['question_id'] ?? widget.question['id'];

    if (questionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Question ID is missing.'),
        ),
      );
      return;
    }

    setState(() {
      _isDeactivating = true;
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

      debugPrint('Deactivate status: ${response.statusCode}');
      debugPrint('Deactivate response: ${response.body}');

      final Map<String, dynamic> data = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : <String, dynamic>{};

      if (!mounted) {
        return;
      }

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message'] ?? 'Question deactivated successfully.',
            ),
          ),
        );

        Navigator.pop(context, true);
      } else {
        final message = data['error'] != null
            ? '${data['message'] ?? 'Failed to deactivate question.'}\n'
                '${data['error']}'
            : data['message'] ?? 'Failed to deactivate question.';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
          ),
        );
      }
    } catch (error) {
      debugPrint('Deactivate question error: $error');

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not deactivate the question: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeactivating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final correctOption =
        widget.question['correct_option']?.toString().toUpperCase() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Question Details'),
        actions: [
          IconButton(
            tooltip: 'Edit Question',
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => QuestionFormScreen(
                    token: widget.token,
                    classId: widget.classId,
                    question: widget.question,
                  ),
                ),
              );

              if (updated == true && context.mounted) {
                Navigator.pop(context, true);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoChip(
                        icon: Icons.menu_book,
                        label: widget.question['subject']?.toString() ??
                            'No subject',
                      ),
                      _InfoChip(
                        icon: Icons.topic,
                        label:
                            widget.question['topic']?.toString() ?? 'No topic',
                      ),
                      _InfoChip(
                        icon: Icons.speed,
                        label: widget.question['difficulty']?.toString() ??
                            'No difficulty',
                      ),
                      _InfoChip(
                        icon: Icons.stars,
                        label: '${widget.question['xp'] ?? 0} XP',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Question',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ContentCard(
                    child: Text(
                      widget.question['question_text']?.toString() ??
                          'No question text.',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Options',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _OptionCard(
                    letter: 'A',
                    text: widget.question['option_a']?.toString() ?? '',
                    isCorrect: correctOption == 'A',
                  ),
                  _OptionCard(
                    letter: 'B',
                    text: widget.question['option_b']?.toString() ?? '',
                    isCorrect: correctOption == 'B',
                  ),
                  _OptionCard(
                    letter: 'C',
                    text: widget.question['option_c']?.toString() ?? '',
                    isCorrect: correctOption == 'C',
                  ),
                  _OptionCard(
                    letter: 'D',
                    text: widget.question['option_d']?.toString() ?? '',
                    isCorrect: correctOption == 'D',
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Hint',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ContentCard(
                    child: Text(
                      _displayOptionalText(widget.question['hint']),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Explanation',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ContentCard(
                    child: Text(
                      _displayOptionalText(widget.question['explanation']),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isDeactivating ? null : _deactivateQuestion,
                      icon: _isDeactivating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.block,
                              color: Colors.red,
                            ),
                      label: Text(
                        _isDeactivating
                            ? 'Deactivating...'
                            : 'Deactivate Question',
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _displayOptionalText(dynamic value) {
    final text = value?.toString().trim() ?? '';

    if (text.isEmpty) {
      return 'Not provided';
    }

    return text;
  }
}

class _ContentCard extends StatelessWidget {
  final Widget child;

  const _ContentCard({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: child,
    );
  }
}

class _OptionCard extends StatelessWidget {
  final String letter;
  final String text;
  final bool isCorrect;

  const _OptionCard({
    required this.letter,
    required this.text,
    required this.isCorrect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCorrect
            ? Colors.green.withOpacity(0.12)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCorrect ? Colors.green : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor:
                isCorrect ? Colors.green : theme.colorScheme.primaryContainer,
            child: Text(
              letter,
              style: TextStyle(
                color: isCorrect
                    ? Colors.white
                    : theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          if (isCorrect)
            const Icon(
              Icons.check_circle,
              color: Colors.green,
            ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(
        icon,
        size: 18,
      ),
      label: Text(label),
    );
  }
}
