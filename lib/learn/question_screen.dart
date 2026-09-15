import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/aoi_config.dart';
import '../services/offline_practice_service.dart';
import '../utils/user_error_message.dart';
import 'result_screen.dart';
import 'widgets/geometry_diagram.dart';

const Color learnBackground = Color(0xFFFBFAF5);
const Color learnSurface = Color(0xFFFFFFFF);
const Color learnBorder = Color(0xFFE6E0D5);
const Color learnText = Color(0xFF171717);
const Color learnMuted = Color(0xFF6F6B68);
const Color learnSoft = Color(0xFFF3EFE7);

const Color learnPrimary = Color(0xFF245E68);
const Color learnOrange = Color(0xFFF28C45);
const Color learnGreen = Color(0xFF27865A);
const Color learnRed = Color(0xFFB42335);
const Color learnYellow = Color(0xFFF2A11F);

class QuestionScreen extends StatefulWidget {
  final int studentId;
  final String token;
  final String subject;
  final String topic;
  final String difficulty;

  const QuestionScreen({
    super.key,
    required this.studentId,
    required this.token,
    required this.subject,
    required this.topic,
    required this.difficulty,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  List<Map<String, dynamic>> _questions = [];
  final List<Map<String, dynamic>> _submittedAnswers = [];

  int? _sessionId;
  int _currentQuestionIndex = 0;
  int? _selectedAnswerIndex;

  bool _isLoading = true;
  bool _isSubmittingPractice = false;
  bool _answerChecked = false;

  String? _errorMessage;

  final _offlinePractice = OfflinePracticeService.instance;

  String get baseUrl {
    return ApiConfig.baseUrl;
  }

  Map<String, dynamic> get _currentQuestion =>
      _questions[_currentQuestionIndex];

  bool get _isLastQuestion => _currentQuestionIndex == _questions.length - 1;

  List<Map<String, String>> get _currentChoices {
    return [
      {
        'option': 'A',
        'text': _currentQuestion['option_a']?.toString() ?? '',
      },
      {
        'option': 'B',
        'text': _currentQuestion['option_b']?.toString() ?? '',
      },
      {
        'option': 'C',
        'text': _currentQuestion['option_c']?.toString() ?? '',
      },
      {
        'option': 'D',
        'text': _currentQuestion['option_d']?.toString() ?? '',
      },
    ];
  }

  String get _correctOption =>
      _currentQuestion['correct_option']?.toString().trim().toUpperCase() ?? '';

  String get _explanation =>
      _currentQuestion['explanation']?.toString().trim() ?? '';

  String? get _selectedOption {
    if (_selectedAnswerIndex == null) {
      return null;
    }

    return _currentChoices[_selectedAnswerIndex!]['option'];
  }

  bool get _selectedAnswerIsCorrect =>
      _selectedOption != null && _selectedOption == _correctOption;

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
      _questions = [];
      _submittedAnswers.clear();
      _sessionId = null;
      _currentQuestionIndex = 0;
      _selectedAnswerIndex = null;
      _answerChecked = false;
      _isSubmittingPractice = false;
    });

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/practice/generate'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${widget.token}',
            },
            body: jsonEncode({
              'subject': widget.subject,
              'topic': widget.topic,
              'difficulty': widget.difficulty,
            }),
          )
          .timeout(const Duration(seconds: 60));

      final dynamic decoded = _decodeJson(response.body);

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(
          _backendMessage(
            decoded,
            fallback: 'Failed to generate questions.',
          ),
        );
      }

      if (decoded is! Map) {
        throw Exception('Invalid server response.');
      }

      final responseData = Map<String, dynamic>.from(decoded);
      final rawQuestions = responseData['questions'];

      if (rawQuestions is! List) {
        throw Exception(
          'Questions were not found in the server response.',
        );
      }

      final generatedSessionId = int.tryParse(
        responseData['session_id']?.toString() ?? '',
      );

      if (generatedSessionId == null) {
        throw Exception(
          'The server did not return a valid session ID.',
        );
      }

      final generatedQuestions = rawQuestions.map<Map<String, dynamic>>(
        (dynamic item) {
          if (item is! Map) {
            throw Exception(
              'A generated question has an invalid format.',
            );
          }

          return Map<String, dynamic>.from(item);
        },
      ).toList();

      if (generatedQuestions.isEmpty) {
        throw Exception('The server returned no questions.');
      }

      for (final question in generatedQuestions) {
        final correctOption =
            question['correct_option']?.toString().trim().toUpperCase() ?? '';

        if (!const ['A', 'B', 'C', 'D'].contains(correctOption)) {
          throw Exception(
            'The backend must return correct_option for every Learn question.',
          );
        }
      }

      if (!mounted) {
        return;
      }

      await _offlinePractice.cacheSession(
        studentId: widget.studentId,
        subject: widget.subject,
        topic: widget.topic,
        difficulty: widget.difficulty,
        serverSessionId: generatedSessionId,
        questions: generatedQuestions,
      );

      setState(() {
        _sessionId = generatedSessionId;
        _questions = generatedQuestions;
        _isLoading = false;
      });
    } on TimeoutException {
      await _loadCachedSession(
        fallbackMessage:
            'No saved practice is available offline. Download practice while online first.',
      );
    } catch (error) {
      await _loadCachedSession(
        fallbackMessage: _cleanError(error),
      );
    }
  }

  Future<void> _loadCachedSession({required String fallbackMessage}) async {
    final cached = _offlinePractice.unfinishedSession(
      studentId: widget.studentId,
      subject: widget.subject,
      topic: widget.topic,
      difficulty: widget.difficulty,
    );

    if (!mounted) {
      return;
    }

    if (cached == null || cached['questions'] is! List) {
      setState(() {
        _isLoading = false;
        _errorMessage = fallbackMessage.contains('No saved')
            ? fallbackMessage
            : 'Unable to connect. Download practice while online first.';
      });
      return;
    }

    final questions = (cached['questions'] as List)
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .toList();
    final answers = (cached['answers'] as List? ?? const [])
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .toList();
    final sessionId = int.tryParse(cached['serverSessionId']?.toString() ?? '');

    if (questions.isEmpty || sessionId == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'The saved practice session is invalid.';
      });
      return;
    }

    setState(() {
      _sessionId = sessionId;
      _questions = questions;
      _submittedAnswers
        ..clear()
        ..addAll(answers);
      _currentQuestionIndex = answers.length.clamp(0, questions.length - 1);
      _isLoading = false;
      _errorMessage = null;
    });
  }

  dynamic _decodeJson(String body) {
    if (body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  String _backendMessage(
    dynamic decoded, {
    required String fallback,
  }) {
    if (decoded is Map) {
      final message = decoded['message']?.toString().trim();
      final error = decoded['error']?.toString().trim();

      if (message != null &&
          message.isNotEmpty &&
          error != null &&
          error.isNotEmpty) {
        return '$message\n$error';
      }

      if (message != null && message.isNotEmpty) {
        return message;
      }

      if (error != null && error.isNotEmpty) {
        return error;
      }
    }

    return fallback;
  }

  String _cleanError(Object error) {
    return userFriendlyError(error);
  }

  Map<String, dynamic>? _diagramLabels() {
    final raw = _currentQuestion['diagram_labels'];

    if (raw == null) {
      return null;
    }

    if (raw is Map<String, dynamic>) {
      return raw;
    }

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);

        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  void _selectAnswer(int index) {
    if (_answerChecked || _isSubmittingPractice) {
      return;
    }

    setState(() {
      _selectedAnswerIndex = index;
    });
  }

  void _checkCurrentAnswer() {
    if (_selectedAnswerIndex == null || _answerChecked) {
      return;
    }

    final questionId = int.tryParse(
      (_currentQuestion['question_id'] ?? _currentQuestion['id'])?.toString() ??
          '',
    );

    if (questionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This question does not have a valid ID.'),
        ),
      );
      return;
    }

    final selectedOption = _selectedOption;

    if (selectedOption == null) {
      return;
    }

    _submittedAnswers.removeWhere(
      (answer) => answer['question_id'] == questionId,
    );

    _submittedAnswers.add({
      'question_id': questionId,
      'selected_option': selectedOption,
    });

    unawaited(
      _offlinePractice.saveAnswers(
        studentId: widget.studentId,
        subject: widget.subject,
        topic: widget.topic,
        difficulty: widget.difficulty,
        answers: _submittedAnswers,
      ),
    );

    setState(() {
      _answerChecked = true;
    });
  }

  Future<void> _continueAfterFeedback() async {
    if (!_answerChecked || _isSubmittingPractice) {
      return;
    }

    if (_isLastQuestion) {
      await _submitPractice();
      return;
    }

    setState(() {
      _currentQuestionIndex += 1;
      _selectedAnswerIndex = null;
      _answerChecked = false;
    });
  }

  Future<void> _submitPractice() async {
    if (_isSubmittingPractice) {
      return;
    }

    if (_sessionId == null) {
      _showMessage(
        'Practice session is unavailable. Please try again.',
      );
      return;
    }

    if (_submittedAnswers.length != _questions.length) {
      _showMessage(
        'Please answer every question before submitting.',
      );
      return;
    }

    setState(() {
      _isSubmittingPractice = true;
    });

    final localScore = _calculateLocalScore();
    final localXp = localScore;

    try {
      await _offlinePractice.queueCompletedSession(
        studentId: widget.studentId,
        serverSessionId: _sessionId!,
        answers: _submittedAnswers,
        score: localScore,
        totalQuestions: _questions.length,
        xpEarned: localXp,
      );

      final synced = await _offlinePractice.synchronize(
        studentId: widget.studentId,
        token: widget.token,
      );
      final submission = synced ??
          PracticeSubmissionResult(
            sessionId: _sessionId!,
            score: localScore,
            totalQuestions: _questions.length,
            xpEarned: localXp,
            pending: true,
            requiresOnlineLogin: _offlinePractice.requiresOnlineLogin,
          );

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            score: submission.score,
            totalQuestions: submission.totalQuestions,
            xpEarned: submission.xpEarned,
            subject: widget.subject,
            topic: widget.topic,
            difficulty: widget.difficulty,
            isPending: submission.pending,
            requiresOnlineLogin: submission.requiresOnlineLogin,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSubmittingPractice = false;
      });

      _showMessage(_cleanError(error));
    }
  }

  int _calculateLocalScore() {
    final answersByQuestion = <int, String>{};
    for (final answer in _submittedAnswers) {
      final questionId = int.tryParse(answer['question_id'].toString());
      if (questionId != null) {
        answersByQuestion[questionId] =
            answer['selected_option']?.toString().toUpperCase() ?? '';
      }
    }

    return _questions.where((question) {
      final questionId = int.tryParse(
        (question['question_id'] ?? question['id'])?.toString() ?? '',
      );
      final correct = question['correct_option']?.toString().toUpperCase();
      return questionId != null && answersByQuestion[questionId] == correct;
    }).length;
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showHint() {
    final hint = _currentQuestion['hint']?.toString().trim();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.lightbulb_rounded,
                color: learnYellow,
              ),
              SizedBox(width: 8),
              Text('Hint'),
            ],
          ),
          content: Text(
            hint == null || hint.isEmpty
                ? 'No hint is available for this question.'
                : hint,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Got it'),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _confirmExit() async {
    if (_questions.isEmpty || _submittedAnswers.isEmpty) {
      return true;
    }

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Leave practice?'),
          content: const Text(
            'Your current Learn session is not finished. Your progress in this session will be lost.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Stay'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Leave',
                style: TextStyle(color: learnRed),
              ),
            ),
          ],
        );
      },
    );

    return shouldExit ?? false;
  }

  Color _subjectColor() {
    switch (widget.subject) {
      case 'Arithmetic':
        return const Color(0xFF245E68);
      case 'Geometry':
        return const Color(0xFF27865A);
      case 'Algebra':
        return const Color(0xFFA855F7);
      case 'Math Literacy':
        return const Color(0xFF0284C7);
      default:
        return learnPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_errorMessage != null) {
      return _buildErrorScreen();
    }

    if (_questions.isEmpty) {
      return _buildEmptyScreen();
    }

    final primaryColor = _subjectColor();
    final progress = (_currentQuestionIndex + 1) / _questions.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }

        final canLeave = await _confirmExit();

        if (canLeave && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: learnBackground,
        appBar: AppBar(
          backgroundColor: learnBackground,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          foregroundColor: learnText,
          title: Text(
            widget.topic,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                    child: _buildProgressHeader(
                      progress: progress,
                      primaryColor: primaryColor,
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildQuestionCard(primaryColor),
                          const SizedBox(height: 18),
                          ...List.generate(
                            _currentChoices.length,
                            (index) {
                              final choice = _currentChoices[index];

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 11),
                                child: _LearnAnswerCard(
                                  option: choice['option'] ?? '',
                                  text: choice['text'] ?? '',
                                  selected: _selectedAnswerIndex == index,
                                  answerChecked: _answerChecked,
                                  isCorrectOption:
                                      choice['option'] == _correctOption,
                                  isSelectedWrong: _answerChecked &&
                                      _selectedAnswerIndex == index &&
                                      choice['option'] != _correctOption,
                                  primaryColor: primaryColor,
                                  onTap: () => _selectAnswer(index),
                                ),
                              );
                            },
                          ),
                          if (_answerChecked) ...[
                            const SizedBox(height: 8),
                            _buildFeedbackCard(primaryColor),
                          ],
                        ],
                      ),
                    ),
                  ),
                  _buildBottomActions(primaryColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeader({
    required double progress,
    required Color primaryColor,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${widget.subject} • ${widget.difficulty}',
                style: const TextStyle(
                  color: learnMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${_currentQuestionIndex + 1}/${_questions.length}',
              style: const TextStyle(
                color: learnText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: learnSoft,
            valueColor: AlwaysStoppedAnimation<Color>(
              primaryColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionCard(Color primaryColor) {
    final diagramType =
        _currentQuestion['diagram_type']?.toString().trim() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: learnSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: learnBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          if (diagramType.isNotEmpty) ...[
            GeometryDiagram(
              type: diagramType,
              labels: _diagramLabels(),
            ),
            const SizedBox(height: 18),
          ],
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '+1 XP',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _currentQuestion['question_text']?.toString() ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: learnText,
              fontSize: 19,
              height: 1.45,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(Color primaryColor) {
    final correctAnswerText = _currentChoices.firstWhere(
      (choice) => choice['option'] == _correctOption,
      orElse: () => {
        'option': _correctOption,
        'text': '',
      },
    )['text'];

    final isCorrect = _selectedAnswerIsCorrect;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey('${_currentQuestionIndex}_feedback'),
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isCorrect
              ? learnGreen.withOpacity(0.08)
              : learnRed.withOpacity(0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isCorrect
                ? learnGreen.withOpacity(0.45)
                : learnRed.withOpacity(0.40),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  color: isCorrect ? learnGreen : learnRed,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isCorrect ? 'Correct!' : 'Not quite',
                    style: TextStyle(
                      color: isCorrect ? learnGreen : learnRed,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  isCorrect ? '+1 XP' : '+0 XP',
                  style: TextStyle(
                    color: isCorrect ? learnGreen : learnRed,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (!isCorrect) ...[
              const SizedBox(height: 16),
              const Text(
                'Correct answer',
                style: TextStyle(
                  color: learnMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '$_correctOption. ${correctAnswerText ?? ''}',
                style: const TextStyle(
                  color: learnText,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Explanation',
              style: TextStyle(
                color: learnMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _explanation.isEmpty
                  ? 'The correct option is $_correctOption.'
                  : _explanation,
              style: const TextStyle(
                color: learnText,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions(Color primaryColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      decoration: const BoxDecoration(
        color: learnSurface,
        border: Border(
          top: BorderSide(color: learnBorder),
        ),
      ),
      child: Row(
        children: [
          if (!_answerChecked) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSubmittingPractice ? null : _showHint,
                icon: const Icon(Icons.lightbulb_outline_rounded),
                label: const Text('Hint'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: _answerChecked ? 1 : 2,
            child: FilledButton(
              onPressed: _isSubmittingPractice
                  ? null
                  : _answerChecked
                      ? _continueAfterFeedback
                      : _selectedAnswerIndex == null
                          ? null
                          : _checkCurrentAnswer,
              style: FilledButton.styleFrom(
                backgroundColor: _answerChecked
                    ? (_selectedAnswerIsCorrect ? learnGreen : learnRed)
                    : learnOrange,
                disabledBackgroundColor: const Color(0xFFE5E1D8),
                disabledForegroundColor: const Color(0xFF96908A),
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isSubmittingPractice
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _answerChecked
                          ? (_isLastQuestion
                              ? 'Finish Practice'
                              : 'Next Question')
                          : 'Submit Answer',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: learnBackground,
      appBar: AppBar(
        backgroundColor: learnBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.topic),
      ),
      body: const Center(
        child: CircularProgressIndicator(
          color: learnPrimary,
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      backgroundColor: learnBackground,
      appBar: AppBar(
        backgroundColor: learnBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.topic),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: learnSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: learnRed.withOpacity(0.25),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 58,
                    color: learnRed,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Unable to start practice',
                    style: TextStyle(
                      color: learnText,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage ?? 'Failed to load practice questions.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: learnMuted,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _fetchQuestions,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try Again'),
                    style: FilledButton.styleFrom(
                      backgroundColor: learnPrimary,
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

  Widget _buildEmptyScreen() {
    return Scaffold(
      backgroundColor: learnBackground,
      appBar: AppBar(
        backgroundColor: learnBackground,
        title: Text(widget.topic),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No questions are available for this topic and difficulty.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: learnMuted,
              fontSize: 17,
            ),
          ),
        ),
      ),
    );
  }
}

class _LearnAnswerCard extends StatelessWidget {
  final String option;
  final String text;
  final bool selected;
  final bool answerChecked;
  final bool isCorrectOption;
  final bool isSelectedWrong;
  final Color primaryColor;
  final VoidCallback onTap;

  const _LearnAnswerCard({
    required this.option,
    required this.text,
    required this.selected,
    required this.answerChecked,
    required this.isCorrectOption,
    required this.isSelectedWrong,
    required this.primaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor = learnSurface;
    Color borderColor = learnBorder;
    Color circleColor = learnSoft;
    Color circleTextColor = learnText;
    IconData? trailingIcon;
    Color? trailingColor;

    if (answerChecked && isCorrectOption) {
      backgroundColor = learnGreen.withOpacity(0.08);
      borderColor = learnGreen;
      circleColor = learnGreen;
      circleTextColor = Colors.white;
      trailingIcon = Icons.check_circle_rounded;
      trailingColor = learnGreen;
    } else if (answerChecked && isSelectedWrong) {
      backgroundColor = learnRed.withOpacity(0.07);
      borderColor = learnRed;
      circleColor = learnRed;
      circleTextColor = Colors.white;
      trailingIcon = Icons.cancel_rounded;
      trailingColor = learnRed;
    } else if (selected) {
      backgroundColor = primaryColor.withOpacity(0.07);
      borderColor = primaryColor;
      circleColor = primaryColor;
      circleTextColor = Colors.white;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: answerChecked ? null : onTap,
        borderRadius: BorderRadius.circular(17),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: borderColor,
              width: selected || isCorrectOption || isSelectedWrong ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    color: circleTextColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: learnText,
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (trailingIcon != null)
                Icon(
                  trailingIcon,
                  color: trailingColor,
                )
              else if (selected)
                Icon(
                  Icons.radio_button_checked_rounded,
                  color: primaryColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
