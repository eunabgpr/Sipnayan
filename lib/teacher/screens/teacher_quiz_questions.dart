import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';

const Color questionBackground = Color(0xFFFBFAF5);
const Color questionSurface = Color(0xFFFFFFFF);
const Color questionBorder = Color(0xFFE6E0D5);

const Color questionPrimary = Color(0xFF245E68);
const Color questionSecondary = Color(0xFFF2A11F);
const Color questionRed = Color(0xFFB42335);
const Color questionGreen = Color(0xFF2D8B72);

const Color questionText = Color(0xFF171717);
const Color questionMuted = Color(0xFF6F6B68);
const Color questionSoft = Color(0xFFF3EFE7);

class TeacherQuizQuestions extends StatefulWidget {
  final String token;
  final int quizId;
  final String quizTitle;
  final String subject;
  final String topic;
  final String difficulty;

  const TeacherQuizQuestions({
    super.key,
    required this.token,
    required this.quizId,
    required this.quizTitle,
    required this.subject,
    required this.topic,
    required this.difficulty,
  });

  @override
  State<TeacherQuizQuestions> createState() => _TeacherQuizQuestionsState();
}

class _TeacherQuizQuestionsState extends State<TeacherQuizQuestions> {
  bool _isLoading = true;
  String? _errorMessage;

  List<_QuizQuestion> _questions = [];

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/api/teacher/quizzes/'
          '${widget.quizId}/questions',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final dynamic decodedBody = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : <String, dynamic>{};

      if (response.statusCode != 200) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        throw Exception(
          message ?? 'Unable to load quiz questions.',
        );
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception(
          'Invalid quiz-question response.',
        );
      }

      final dynamic rawQuestions = decodedBody['questions'];

      if (rawQuestions is! List) {
        throw Exception(
          'Quiz-question list is missing.',
        );
      }

      final questions = rawQuestions.whereType<Map>().map((item) {
        final data = Map<String, dynamic>.from(item);

        return _QuizQuestion(
          questionId: _toInt(
            data['question_id'],
          ),
          quizId: _toInt(
            data['quiz_id'],
          ),
          subject: data['subject']?.toString() ?? widget.subject,
          topic: data['topic']?.toString() ?? widget.topic,
          difficulty: data['difficulty']?.toString() ?? widget.difficulty,
          questionText: data['question_text']?.toString() ?? '',
          imageUrl: _cleanNullableString(
            data['image_url'],
          ),
          optionA: data['option_a']?.toString() ?? '',
          optionB: data['option_b']?.toString() ?? '',
          optionC: data['option_c']?.toString() ?? '',
          optionD: data['option_d']?.toString() ?? '',
          correctAnswer:
              data['correct_answer']?.toString().toUpperCase() ?? 'A',
          hint: data['hint']?.toString() ?? '',
          explanation: data['explanation']?.toString() ?? '',
          expReward: _toInt(
            data['exp_reward'],
            defaultValue: 1,
          ),
        );
      }).toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = error.toString().replaceFirst(
              'Exception: ',
              '',
            );

        _isLoading = false;
      });
    }
  }

  int _toInt(
    dynamic value, {
    int defaultValue = 0,
  }) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        defaultValue;
  }

  String? _cleanNullableString(
    dynamic value,
  ) {
    final text = value?.toString().trim() ?? '';

    return text.isEmpty ? null : text;
  }

  Future<void> _openQuestionForm({
    _QuizQuestion? question,
  }) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _QuizQuestionFormScreen(
          token: widget.token,
          quizId: widget.quizId,
          subject: widget.subject,
          topic: widget.topic,
          difficulty: widget.difficulty,
          question: question,
        ),
      ),
    );

    if (changed == true) {
      await _fetchQuestions();
    }
  }

  Future<void> _deleteQuestion(
    _QuizQuestion question,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Question'),
          content: const Text(
            'Are you sure you want to delete this question?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: questionRed,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      final response = await http.delete(
        Uri.parse(
          '$baseUrl/api/teacher/quizzes/'
          '${widget.quizId}/questions/'
          '${question.questionId}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final dynamic decodedBody = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : <String, dynamic>{};

      if (response.statusCode != 200) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        throw Exception(
          message ?? 'Unable to delete question.',
        );
      }

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decodedBody is Map<String, dynamic>
                ? decodedBody['message'] ?? 'Question deleted.'
                : 'Question deleted.',
          ),
        ),
      );

      await _fetchQuestions();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: questionBackground,
      appBar: AppBar(
        backgroundColor: questionBackground,
        surfaceTintColor: questionBackground,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.quizTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: questionText,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Text(
              'Manage Questions',
              style: TextStyle(
                color: questionMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh questions',
            onPressed: _isLoading ? null : _fetchQuestions,
            icon: const Icon(
              Icons.refresh_rounded,
              color: questionPrimary,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'teacher_quiz_questions_${widget.quizId}',
        backgroundColor: questionPrimary,
        foregroundColor: Colors.white,
        onPressed: () {
          _openQuestionForm();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Question'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchQuestions,
          color: questionPrimary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  8,
                  18,
                  96,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 760,
                      ),
                      child: _buildContent(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const SizedBox(
        height: 500,
        child: Center(
          child: CircularProgressIndicator(
            color: questionPrimary,
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return _QuestionErrorState(
        message: _errorMessage!,
        onRetry: _fetchQuestions,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildClassificationCard(),
        const SizedBox(height: 14),
        _buildSummaryCard(),
        const SizedBox(height: 20),
        Text(
          '${_questions.length} question'
          '${_questions.length == 1 ? '' : 's'}',
          style: const TextStyle(
            color: questionText,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (_questions.isEmpty)
          const _EmptyQuestionState()
        else
          for (int index = 0; index < _questions.length; index++) ...[
            _QuestionCard(
              number: index + 1,
              question: _questions[index],
              baseUrl: baseUrl,
              onEdit: () {
                _openQuestionForm(
                  question: _questions[index],
                );
              },
              onDelete: () {
                _deleteQuestion(
                  _questions[index],
                );
              },
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  Widget _buildClassificationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: questionSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: questionBorder,
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _QuestionChip(
            icon: Icons.school_outlined,
            text: widget.subject,
            color: questionPrimary,
          ),
          _QuestionChip(
            icon: Icons.topic_outlined,
            text: widget.topic,
          ),
          _QuestionChip(
            icon: Icons.speed_rounded,
            text: widget.difficulty,
            color: questionSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final totalExp = _questions.fold<int>(
      0,
      (sum, question) => sum + question.expReward,
    );

    final imageCount = _questions
        .where(
          (question) => question.imageUrl != null,
        )
        .length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: questionPrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: _QuestionSummaryMetric(
              value: '${_questions.length}',
              label: 'Questions',
            ),
          ),
          const _QuestionSummaryDivider(),
          Expanded(
            child: _QuestionSummaryMetric(
              value: '$totalExp',
              label: 'Total EXP',
            ),
          ),
          const _QuestionSummaryDivider(),
          Expanded(
            child: _QuestionSummaryMetric(
              value: '$imageCount',
              label: 'With Images',
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizQuestionFormScreen extends StatefulWidget {
  final String token;
  final int quizId;
  final String subject;
  final String topic;
  final String difficulty;
  final _QuizQuestion? question;

  const _QuizQuestionFormScreen({
    required this.token,
    required this.quizId,
    required this.subject,
    required this.topic,
    required this.difficulty,
    this.question,
  });

  @override
  State<_QuizQuestionFormScreen> createState() =>
      _QuizQuestionFormScreenState();
}

class _QuizQuestionFormScreenState extends State<_QuizQuestionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _questionController;

  late final TextEditingController _optionAController;

  late final TextEditingController _optionBController;

  late final TextEditingController _optionCController;

  late final TextEditingController _optionDController;

  late final TextEditingController _hintController;

  late final TextEditingController _explanationController;

  late final TextEditingController _expRewardController;

  String _correctAnswer = 'A';

  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;

  String? _existingImageUrl;

  bool _removeExistingImage = false;
  bool _isPickingImage = false;
  bool _isSaving = false;

  bool get isEditing => widget.question != null;

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  @override
  void initState() {
    super.initState();

    final question = widget.question;

    _questionController = TextEditingController(
      text: question?.questionText ?? '',
    );

    _optionAController = TextEditingController(
      text: question?.optionA ?? '',
    );

    _optionBController = TextEditingController(
      text: question?.optionB ?? '',
    );

    _optionCController = TextEditingController(
      text: question?.optionC ?? '',
    );

    _optionDController = TextEditingController(
      text: question?.optionD ?? '',
    );

    _hintController = TextEditingController(
      text: question?.hint ?? '',
    );

    _explanationController = TextEditingController(
      text: question?.explanation ?? '',
    );

    _expRewardController = TextEditingController(
      text: '${question?.expReward ?? 1}',
    );

    _correctAnswer = question?.correctAnswer ?? 'A';

    _existingImageUrl = question?.imageUrl;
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
    _expRewardController.dispose();

    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isPickingImage) {
      return;
    }

    setState(() {
      _isPickingImage = true;
    });

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1800,
      );

      if (image == null || !mounted) {
        return;
      }

      final bytes = await image.readAsBytes();

      const maxBytes = 5 * 1024 * 1024;

      if (bytes.length > maxBytes) {
        if (!mounted) {
          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The selected image exceeds the 5 MB limit.',
            ),
          ),
        );

        return;
      }

      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
        _removeExistingImage = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to select image: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _selectedImageBytes = null;

      if (_existingImageUrl != null) {
        _removeExistingImage = true;
      }
    });
  }

  MediaType _getImageMediaType(String filename) {
    final lowerName = filename.toLowerCase();

    if (lowerName.endsWith('.png')) {
      return MediaType('image', 'png');
    }

    if (lowerName.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }

    return MediaType('image', 'jpeg');
  }

  Future<void> _saveQuestion() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final uri = isEditing
          ? Uri.parse(
              '$baseUrl/api/teacher/quizzes/'
              '${widget.quizId}/questions/'
              '${widget.question!.questionId}',
            )
          : Uri.parse(
              '$baseUrl/api/teacher/quizzes/'
              '${widget.quizId}/questions',
            );

      final request = http.MultipartRequest(
        isEditing ? 'PUT' : 'POST',
        uri,
      );

      request.headers['Authorization'] = 'Bearer ${widget.token}';

      request.fields.addAll({
        'subject': widget.subject,
        'topic': widget.topic,
        'difficulty': widget.difficulty,
        'question_text': _questionController.text.trim(),
        'option_a': _optionAController.text.trim(),
        'option_b': _optionBController.text.trim(),
        'option_c': _optionCController.text.trim(),
        'option_d': _optionDController.text.trim(),
        'correct_answer': _correctAnswer,
        'hint': _hintController.text.trim(),
        'explanation': _explanationController.text.trim(),
        'exp_reward': _expRewardController.text.trim(),
        'remove_image': _removeExistingImage ? 'true' : 'false',
      });

      if (_selectedImage != null && _selectedImageBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            _selectedImageBytes!,
            filename: _selectedImage!.name,
            contentType: _getImageMediaType(
              _selectedImage!.name,
            ),
          ),
        );
      }

      final streamedResponse = await request.send();

      final response = await http.Response.fromStream(streamedResponse);

      dynamic decodedBody;

      if (response.body.isNotEmpty) {
        try {
          decodedBody = jsonDecode(response.body);
        } catch (_) {
          decodedBody = null;
        }
      }

      final expectedStatus = isEditing ? 200 : 201;

      if (response.statusCode != expectedStatus) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        final backendError =
            decodedBody is Map<String, dynamic> ? decodedBody['error'] : null;

        final fallbackMessage = response.body.trim().isEmpty
            ? 'Unable to save question.'
            : 'Server returned an invalid response. '
                'Status: ${response.statusCode}.';

        throw Exception(
          backendError == null
              ? message ?? fallbackMessage
              : '${message ?? 'Unable to save question.'}\n$backendError',
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: questionBackground,
      appBar: AppBar(
        backgroundColor: questionBackground,
        surfaceTintColor: questionBackground,
        title: Text(
          isEditing ? 'Edit Question' : 'Add Question',
          style: const TextStyle(
            color: questionText,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 650,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildClassification(),
                    const SizedBox(
                      height: 18,
                    ),
                    TextFormField(
                      controller: _questionController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Question',
                        prefixIcon: Icon(
                          Icons.help_outline_rounded,
                        ),
                      ),
                      validator: _requiredValidator,
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    _buildImagePicker(),
                    const SizedBox(
                      height: 16,
                    ),
                    _buildOptionField(
                      label: 'Option A',
                      controller: _optionAController,
                      letter: 'A',
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    _buildOptionField(
                      label: 'Option B',
                      controller: _optionBController,
                      letter: 'B',
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    _buildOptionField(
                      label: 'Option C',
                      controller: _optionCController,
                      letter: 'C',
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    _buildOptionField(
                      label: 'Option D',
                      controller: _optionDController,
                      letter: 'D',
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    DropdownButtonFormField<String>(
                      value: _correctAnswer,
                      decoration: const InputDecoration(
                        labelText: 'Correct answer',
                        prefixIcon: Icon(
                          Icons.check_circle_outline_rounded,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'A',
                          child: Text(
                            'Option A',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'B',
                          child: Text(
                            'Option B',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'C',
                          child: Text(
                            'Option C',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'D',
                          child: Text(
                            'Option D',
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }

                        setState(() {
                          _correctAnswer = value;
                        });
                      },
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    TextFormField(
                      controller: _hintController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Hint (optional)',
                        prefixIcon: Icon(
                          Icons.lightbulb_outline,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    TextFormField(
                      controller: _explanationController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Explanation',
                        prefixIcon: Icon(
                          Icons.description_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    TextFormField(
                      controller: _expRewardController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'EXP reward',
                        prefixIcon: Icon(
                          Icons.star_outline_rounded,
                        ),
                      ),
                      validator: (value) {
                        final parsed = int.tryParse(
                          value?.trim() ?? '',
                        );

                        if (parsed == null || parsed < 0 || parsed > 100) {
                          return 'Enter a value from 0 to 100.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(
                      height: 22,
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : _saveQuestion,
                        style: FilledButton.styleFrom(
                          backgroundColor: questionPrimary,
                          padding: const EdgeInsets.symmetric(
                            vertical: 15,
                          ),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.save_rounded,
                              ),
                        label: Text(
                          isEditing ? 'Save Changes' : 'Add Question',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClassification() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: questionSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _QuestionChip(
            icon: Icons.school_outlined,
            text: widget.subject,
            color: questionPrimary,
          ),
          _QuestionChip(
            icon: Icons.topic_outlined,
            text: widget.topic,
          ),
          _QuestionChip(
            icon: Icons.speed_rounded,
            text: widget.difficulty,
            color: questionSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildImagePicker() {
    final hasSelectedImage = _selectedImageBytes != null;

    final hasExistingImage = _existingImageUrl != null && !_removeExistingImage;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: questionSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: questionBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.image_outlined,
                color: questionPrimary,
              ),
              SizedBox(width: 8),
              Text(
                'Question Image',
                style: TextStyle(
                  color: questionText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(width: 6),
              Text(
                '(optional)',
                style: TextStyle(
                  color: questionMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (hasSelectedImage || hasExistingImage) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(
                14,
              ),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(
                  maxHeight: 300,
                ),
                color: questionSoft,
                child: hasSelectedImage
                    ? Image.memory(
                        _selectedImageBytes!,
                        fit: BoxFit.contain,
                      )
                    : Image.network(
                        '$baseUrl$_existingImageUrl',
                        fit: BoxFit.contain,
                        errorBuilder: (
                          context,
                          error,
                          stackTrace,
                        ) {
                          return const SizedBox(
                            height: 180,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.broken_image_outlined,
                                    size: 42,
                                    color: questionMuted,
                                  ),
                                  SizedBox(
                                    height: 8,
                                  ),
                                  Text(
                                    'Unable to load image.',
                                    style: TextStyle(
                                      color: questionMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isPickingImage ? null : _pickImage,
                  icon: _isPickingImage
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.add_photo_alternate_outlined,
                        ),
                  label: Text(
                    hasSelectedImage || hasExistingImage
                        ? 'Change Image'
                        : 'Choose Image',
                  ),
                ),
              ),
              if (hasSelectedImage || hasExistingImage) ...[
                const SizedBox(
                  width: 10,
                ),
                IconButton.outlined(
                  tooltip: 'Remove image',
                  onPressed: _removeImage,
                  color: questionRed,
                  icon: const Icon(
                    Icons.delete_outline,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Accepted: JPG, PNG, or WebP. Maximum size: 5 MB.',
            style: TextStyle(
              color: questionMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  TextFormField _buildOptionField({
    required String label,
    required TextEditingController controller,
    required String letter,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: CircleAvatar(
            radius: 14,
            backgroundColor: questionSoft,
            child: Text(
              letter,
              style: const TextStyle(
                color: questionPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
      validator: _requiredValidator,
    );
  }

  String? _requiredValidator(
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }

    return null;
  }
}

class _QuizQuestion {
  final int questionId;
  final int quizId;

  final String subject;
  final String topic;
  final String difficulty;

  final String questionText;
  final String? imageUrl;

  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;

  final String correctAnswer;
  final String hint;
  final String explanation;

  final int expReward;

  const _QuizQuestion({
    required this.questionId,
    required this.quizId,
    required this.subject,
    required this.topic,
    required this.difficulty,
    required this.questionText,
    required this.imageUrl,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.correctAnswer,
    required this.hint,
    required this.explanation,
    required this.expReward,
  });
}

class _QuestionCard extends StatelessWidget {
  final int number;
  final _QuizQuestion question;
  final String baseUrl;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _QuestionCard({
    required this.number,
    required this.question,
    required this.baseUrl,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: questionSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: questionBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: questionSoft,
                  borderRadius: BorderRadius.circular(
                    12,
                  ),
                ),
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: questionPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  question.questionText,
                  style: const TextStyle(
                    color: questionText,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(
                        color: questionRed,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (question.imageUrl != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(
                14,
              ),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(
                  maxHeight: 260,
                ),
                color: questionSoft,
                child: Image.network(
                  '$baseUrl${question.imageUrl}',
                  fit: BoxFit.contain,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return const SizedBox(
                      height: 150,
                      child: Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 42,
                          color: questionMuted,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          _OptionPreview(
            letter: 'A',
            text: question.optionA,
            isCorrect: question.correctAnswer == 'A',
          ),
          const SizedBox(height: 8),
          _OptionPreview(
            letter: 'B',
            text: question.optionB,
            isCorrect: question.correctAnswer == 'B',
          ),
          const SizedBox(height: 8),
          _OptionPreview(
            letter: 'C',
            text: question.optionC,
            isCorrect: question.correctAnswer == 'C',
          ),
          const SizedBox(height: 8),
          _OptionPreview(
            letter: 'D',
            text: question.optionD,
            isCorrect: question.correctAnswer == 'D',
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _QuestionChip(
                icon: Icons.check_circle_outline_rounded,
                text: 'Correct: ${question.correctAnswer}',
                color: questionPrimary,
              ),
              _QuestionChip(
                icon: Icons.star_outline_rounded,
                text: '${question.expReward} EXP',
                color: questionSecondary,
              ),
              if (question.imageUrl != null)
                const _QuestionChip(
                  icon: Icons.image_outlined,
                  text: 'Has image',
                  color: questionGreen,
                ),
              if (question.hint.isNotEmpty)
                const _QuestionChip(
                  icon: Icons.lightbulb_outline,
                  text: 'Has hint',
                ),
              if (question.explanation.isNotEmpty)
                const _QuestionChip(
                  icon: Icons.description_outlined,
                  text: 'Has explanation',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionPreview extends StatelessWidget {
  final String letter;
  final String text;
  final bool isCorrect;

  const _OptionPreview({
    required this.letter,
    required this.text,
    required this.isCorrect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: isCorrect ? const Color(0xFFE8F5EE) : questionSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCorrect ? questionPrimary : questionBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCorrect ? questionPrimary : questionSurface,
              shape: BoxShape.circle,
            ),
            child: Text(
              letter,
              style: TextStyle(
                color: isCorrect ? Colors.white : questionText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: questionText,
              ),
            ),
          ),
          if (isCorrect)
            const Icon(
              Icons.check_rounded,
              color: questionPrimary,
            ),
        ],
      ),
    );
  }
}

class _QuestionChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _QuestionChip({
    required this.icon,
    required this.text,
    this.color = questionMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: questionSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionSummaryMetric extends StatelessWidget {
  final String value;
  final String label;

  const _QuestionSummaryMetric({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _QuestionSummaryDivider extends StatelessWidget {
  const _QuestionSummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 42,
      color: Colors.white.withOpacity(0.18),
    );
  }
}

class _EmptyQuestionState extends StatelessWidget {
  const _EmptyQuestionState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: questionSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: questionBorder,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.help_outline_rounded,
            size: 48,
            color: questionMuted,
          ),
          SizedBox(height: 10),
          Text(
            'No questions yet',
            style: TextStyle(
              color: questionText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Use the Add Question button to create the first question.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: questionMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _QuestionErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: questionSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF0CDD2),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 46,
            color: questionRed,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load questions',
            style: TextStyle(
              color: questionText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: questionMuted,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: questionPrimary,
            ),
            icon: const Icon(
              Icons.refresh_rounded,
            ),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
