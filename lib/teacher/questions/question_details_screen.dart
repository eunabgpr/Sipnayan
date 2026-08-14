import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'question_form_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Color(0xFFFFFFFF);
const Color _primary = Color(0xFF245E68);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);
const Color _softPrimary = Color(0xFFDCEBED);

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
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: _text,
        title: const Text('Question Details'),
        titleTextStyle: const TextStyle(
          color: _text,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        actions: [
          IconButton.filledTonal(
            tooltip: 'Edit Question',
            icon: const Icon(Icons.edit),
            style: IconButton.styleFrom(
              backgroundColor: _softPrimary,
              foregroundColor: _primary,
            ),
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
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Review the question, answer choices, and learning support details.',
                    style: TextStyle(color: _muted, height: 1.4),
                  ),
                  const SizedBox(height: 18),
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
                      color: _text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ContentCard(
                    child: Text(
                      widget.question['question_text']?.toString() ??
                          'No question text.',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: _text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Options',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: _text,
                      fontWeight: FontWeight.w800,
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
                      color: _text,
                      fontWeight: FontWeight.w800,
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
                      color: _text,
                      fontWeight: FontWeight.w800,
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
                        side: const BorderSide(color: Color(0xFFB42335)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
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
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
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
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCorrect ? const Color(0xFFE8F5E9) : _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isCorrect ? const Color(0xFF2E7D32) : _border,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isCorrect ? const Color(0xFF2E7D32) : _softPrimary,
            child: Text(
              letter,
              style: TextStyle(
                color: isCorrect ? Colors.white : _primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: _text, fontSize: 16),
            ),
          ),
          if (isCorrect)
            const Icon(
              Icons.check_circle,
              color: Color(0xFF2E7D32),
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
      backgroundColor: _surface,
      side: const BorderSide(color: _border),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      avatar: Icon(
        icon,
        size: 18,
        color: _primary,
      ),
      label: Text(
        label,
        style: const TextStyle(color: _text, fontWeight: FontWeight.w600),
      ),
    );
  }
}
