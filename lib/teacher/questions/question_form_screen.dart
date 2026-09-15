import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Color(0xFFFFFFFF);
const Color _primary = Color(0xFF245E68);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);

class QuestionFormScreen extends StatefulWidget {
  final String token;
  final int? classId;
  final Map<String, dynamic>? question;

  const QuestionFormScreen({
    super.key,
    required this.token,
    this.classId,
    this.question,
  });

  @override
  State<QuestionFormScreen> createState() => _QuestionFormScreenState();
}

class _QuestionFormScreenState extends State<QuestionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  bool get _isEditing => widget.question != null;
  final _questionController = TextEditingController();
  final _optionAController = TextEditingController();
  final _optionBController = TextEditingController();
  final _optionCController = TextEditingController();
  final _optionDController = TextEditingController();
  final _hintController = TextEditingController();
  final _explanationController = TextEditingController();
  final _xpController = TextEditingController(text: '10');

  final Map<String, List<String>> _subjectTopics = {
    'Arithmetic': [
      'Basic Operations',
      'Fractions',
      'Decimals',
      'Ratios',
      'Percentages',
    ],
    'Math Literacy': [
      'Money & Finance',
      'Graphs & Charts',
      'Measurement',
      'Data Interpretation',
      'Time & Schedules',
    ],
    'Geometry': [
      'Properties of Trapezoids and Kites',
      'Triangle Congruence, CPCTC, and Two-Column Proofs',
    ],
    'Algebra': [
      'Quadratic Functions — Modeling, Graphing, and Transformations',
      'Solving Quadratic Equations',
    ],
  };

  String _selectedSubject = 'Arithmetic';
  String _selectedTopic = 'Basic Operations';

  String _difficulty = 'Easy';
  String _correctOption = 'A';
  bool _isSaving = false;

  final String baseUrl = 'https://sipnayan-backend-production.up.railway.app';

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final question = widget.question!;

      _selectedSubject = question['subject']?.toString() ?? 'Arithmetic';

      final availableTopics =
          _subjectTopics[_selectedSubject] ?? _subjectTopics['Arithmetic']!;

      final savedTopic = question['topic']?.toString();

      _selectedTopic = availableTopics.contains(savedTopic)
          ? savedTopic!
          : availableTopics.first;

      _difficulty = question['difficulty']?.toString() ?? 'Easy';

      _correctOption =
          question['correct_option']?.toString().toUpperCase() ?? 'A';

      _questionController.text = question['question_text']?.toString() ?? '';

      _optionAController.text = question['option_a']?.toString() ?? '';

      _optionBController.text = question['option_b']?.toString() ?? '';

      _optionCController.text = question['option_c']?.toString() ?? '';

      _optionDController.text = question['option_d']?.toString() ?? '';

      _hintController.text = question['hint']?.toString() ?? '';

      _explanationController.text = question['explanation']?.toString() ?? '';

      _xpController.text = question['xp']?.toString() ?? '10';
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    _optionAController.dispose();
    _optionBController.dispose();
    _optionCController.dispose();
    _optionDController.dispose();
    _hintController.dispose();
    _explanationController.dispose();
    _xpController.dispose();
    super.dispose();
  }

  Future<void> _saveQuestion() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final questionId =
          widget.question?['question_id'] ?? widget.question?['id'];

      if (_isEditing && questionId == null) {
        throw Exception('Question ID is missing.');
      }

      final uri = _isEditing
          ? Uri.parse(
              '$baseUrl/api/practice-questions/$questionId',
            )
          : Uri.parse(
              '$baseUrl/api/practice-questions',
            );

      final requestBody = jsonEncode({
        'class_id': widget.classId,
        'subject': _selectedSubject,
        'topic': _selectedTopic,
        'difficulty': _difficulty,
        'question_text': _questionController.text.trim(),
        'option_a': _optionAController.text.trim(),
        'option_b': _optionBController.text.trim(),
        'option_c': _optionCController.text.trim(),
        'option_d': _optionDController.text.trim(),
        'correct_option': _correctOption,
        'hint': _hintController.text.trim(),
        'explanation': _explanationController.text.trim(),
        'xp': int.tryParse(_xpController.text.trim()) ?? 10,
      });

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

      final response = _isEditing
          ? await http.put(
              uri,
              headers: headers,
              body: requestBody,
            )
          : await http.post(
              uri,
              headers: headers,
              body: requestBody,
            );

      debugPrint('Request URL: $uri');
      debugPrint('Status code: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      final Map<String, dynamic> data = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : <String, dynamic>{};

      if (!mounted) return;

      final success =
          _isEditing ? response.statusCode == 200 : response.statusCode == 201;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message'] ??
                  (_isEditing
                      ? 'Question updated successfully.'
                      : 'Question created successfully.'),
            ),
          ),
        );

        Navigator.pop(context, true);
      } else {
        final defaultMessage = _isEditing
            ? 'Failed to update question.'
            : 'Failed to create question.';

        final message = data['error'] != null
            ? '${data['message'] ?? defaultMessage}\n${data['error']}'
            : data['message'] ?? defaultMessage;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (error) {
      debugPrint('Save question error: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save the question: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }

    return null;
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _muted),
      filled: true,
      fillColor: _surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    bool required = true,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: required ? _requiredValidator : null,
        decoration: _fieldDecoration(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: _text,
        title: Text(
          _isEditing ? 'Edit Question' : 'Add Question',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: _text,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                children: [
                  Text(
                    _isEditing
                        ? 'Update the practice question and its answer details.'
                        : 'Create a new question for student practice activities.',
                    style: const TextStyle(color: _muted, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: _selectedSubject,
                    isExpanded: true,
                    decoration: _fieldDecoration('Subject'),
                    items: _subjectTopics.keys.map((subject) {
                      return DropdownMenuItem<String>(
                        value: subject,
                        child: Text(subject),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        _selectedSubject = value;
                        _selectedTopic = _subjectTopics[value]!.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedTopic,
                    isExpanded: true,
                    decoration: _fieldDecoration('Topic'),
                    items: _subjectTopics[_selectedSubject]!.map((topic) {
                      return DropdownMenuItem<String>(
                        value: topic,
                        child: Text(
                          topic,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        _selectedTopic = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _difficulty,
                    decoration: _fieldDecoration('Difficulty'),
                    items: const [
                      DropdownMenuItem(
                        value: 'Easy',
                        child: Text('Easy'),
                      ),
                      DropdownMenuItem(
                        value: 'Medium',
                        child: Text('Medium'),
                      ),
                      DropdownMenuItem(
                        value: 'Hard',
                        child: Text('Hard'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _difficulty = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _questionController,
                    label: 'Question',
                    maxLines: 3,
                  ),
                  _buildTextField(
                    controller: _optionAController,
                    label: 'Option A',
                  ),
                  _buildTextField(
                    controller: _optionBController,
                    label: 'Option B',
                  ),
                  _buildTextField(
                    controller: _optionCController,
                    label: 'Option C',
                  ),
                  _buildTextField(
                    controller: _optionDController,
                    label: 'Option D',
                  ),
                  DropdownButtonFormField<String>(
                    value: _correctOption,
                    decoration: _fieldDecoration('Correct Option'),
                    items: const [
                      DropdownMenuItem(
                        value: 'A',
                        child: Text('A'),
                      ),
                      DropdownMenuItem(
                        value: 'B',
                        child: Text('B'),
                      ),
                      DropdownMenuItem(
                        value: 'C',
                        child: Text('C'),
                      ),
                      DropdownMenuItem(
                        value: 'D',
                        child: Text('D'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _correctOption = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _hintController,
                    label: 'Hint',
                    maxLines: 2,
                    required: false,
                  ),
                  _buildTextField(
                    controller: _explanationController,
                    label: 'Explanation',
                    maxLines: 3,
                    required: false,
                  ),
                  _buildTextField(
                    controller: _xpController,
                    label: 'XP',
                    keyboardType: TextInputType.number,
                  ),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _saveQuestion,
                    style: FilledButton.styleFrom(
                      backgroundColor: _primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _primary.withOpacity(0.55),
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            _isEditing ? Icons.edit : Icons.save,
                          ),
                    label: Text(
                      _isSaving
                          ? 'Saving...'
                          : _isEditing
                              ? 'Save Changes'
                              : 'Create Question',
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
}
