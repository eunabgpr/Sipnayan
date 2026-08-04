import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'result_screen.dart';
import 'widgets/answer_tile.dart';
import 'widgets/geometry_diagram.dart';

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
  String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000';
    }

    return 'http://10.0.2.2:3000';
  }

  List<Map<String, dynamic>> questions = [];

  int? sessionId;

  final List<Map<String, dynamic>> submittedAnswers = [];

  int currentQuestionIndex = 0;
  int? selectedAnswerIndex;

  bool isLoading = true;
  bool isSubmitting = false;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Map<String, dynamic> get currentQuestion {
    return questions[currentQuestionIndex];
  }

  Map<String, dynamic>? _diagramLabels() {
    final raw = currentQuestion['diagram_labels'];

    if (raw == null) {
      return null;
    }

    if (raw is Map<String, dynamic>) {
      return raw;
    }

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);

        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    return null;
  }

  List<Map<String, String>> get currentChoices {
    return [
      {
        'option': 'A',
        'text': currentQuestion['option_a']?.toString() ?? '',
      },
      {
        'option': 'B',
        'text': currentQuestion['option_b']?.toString() ?? '',
      },
      {
        'option': 'C',
        'text': currentQuestion['option_c']?.toString() ?? '',
      },
      {
        'option': 'D',
        'text': currentQuestion['option_d']?.toString() ?? '',
      },
    ];
  }

  Future<void> _fetchQuestions() async {
    setState(() {
      isLoading = true;
      errorMessage = null;

      questions = [];
      submittedAnswers.clear();

      sessionId = null;
      currentQuestionIndex = 0;
      selectedAnswerIndex = null;
    });

    try {
      final Uri uri = Uri.parse(
        '$baseUrl/api/practice/generate',
      );

      debugPrint('GENERATE URL: $uri');
      debugPrint('SUBJECT: ${widget.subject}');
      debugPrint('TOPIC: ${widget.topic}');
      debugPrint('DIFFICULTY: ${widget.difficulty}');

      final response = await http
          .post(
            uri,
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
          .timeout(
            const Duration(seconds: 60),
          );

      debugPrint(
        'GENERATE STATUS: ${response.statusCode}',
      );
      debugPrint(
        'GENERATE BODY: ${response.body}',
      );

      final dynamic decoded = jsonDecode(
        response.body,
      );

      if (!mounted) {
        return;
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        String message = 'Failed to generate questions.';

        if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
        }

        throw Exception(message);
      }

      if (decoded is! Map) {
        throw Exception(
          'Invalid server response.',
        );
      }

      final Map<String, dynamic> responseData =
          Map<String, dynamic>.from(decoded);

      final dynamic questionsData = responseData['questions'];

      if (questionsData is! List) {
        throw Exception(
          'Questions were not found in the server response.',
        );
      }

      final int? generatedSessionId = int.tryParse(
        responseData['session_id']?.toString() ?? '',
      );

      if (generatedSessionId == null) {
        throw Exception(
          'The server did not return a valid session ID.',
        );
      }

      final List<Map<String, dynamic>> generatedQuestions =
          questionsData.map<Map<String, dynamic>>(
        (dynamic question) {
          if (question is! Map) {
            throw Exception(
              'A generated question has an invalid format.',
            );
          }

          return Map<String, dynamic>.from(
            question,
          );
        },
      ).toList();

      if (generatedQuestions.isEmpty) {
        throw Exception(
          'The server returned no questions.',
        );
      }

      setState(() {
        sessionId = generatedSessionId;
        questions = generatedQuestions;

        currentQuestionIndex = 0;
        selectedAnswerIndex = null;

        isLoading = false;
        errorMessage = null;
      });
    } on TimeoutException catch (error) {
      debugPrint('GENERATE TIMEOUT: $error');

      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage =
            'The request timed out. Make sure the backend is running and accessible.';
      });
    } on FormatException catch (error) {
      debugPrint(
        'INVALID JSON RESPONSE: $error',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = 'The server returned an invalid response.';
      });
    } catch (error) {
      debugPrint(
        'FETCH QUESTIONS ERROR: $error',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = error.toString().replaceFirst(
              'Exception: ',
              '',
            );
      });
    }
  }

  void _selectAnswer(int index) {
    if (isSubmitting) {
      return;
    }

    setState(() {
      selectedAnswerIndex = index;
    });
  }

  void _submitCurrentAnswer() {
    if (selectedAnswerIndex == null) {
      return;
    }

    final List<Map<String, String>> choices = currentChoices;

    final Map<String, String> selectedChoice = choices[selectedAnswerIndex!];

    final int? questionId = int.tryParse(
      (currentQuestion['question_id'] ?? currentQuestion['id'])?.toString() ??
          '',
    );

    if (questionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This question does not have a valid ID.',
          ),
        ),
      );

      return;
    }

    final String? selectedOption = selectedChoice['option'];

    if (selectedOption == null) {
      return;
    }

    submittedAnswers.removeWhere(
      (answer) => answer['question_id'] == questionId,
    );

    submittedAnswers.add({
      'question_id': questionId,
      'selected_option': selectedOption,
    });

    _showAnswerSavedSheet();
  }

  void _showAnswerSavedSheet() {
    final bool isLastQuestion = currentQuestionIndex == questions.length - 1;

    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            24,
            24,
            24,
            32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 34,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Answer saved',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                isLastQuestion
                    ? 'You have answered all questions. Submit your practice to see your score.'
                    : 'Your answer has been recorded. Continue to the next question.',
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);

                    if (isLastQuestion) {
                      _submitPractice();
                    } else {
                      _goToNextQuestion();
                    }
                  },
                  child: Text(
                    isLastQuestion ? 'Submit Practice' : 'Next Question',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _goToNextQuestion() {
    if (currentQuestionIndex >= questions.length - 1) {
      return;
    }

    setState(() {
      currentQuestionIndex++;
      selectedAnswerIndex = null;
    });
  }

  Future<void> _submitPractice() async {
    if (isSubmitting) {
      return;
    }

    if (sessionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Practice session is unavailable. Please try again.',
          ),
        ),
      );

      return;
    }

    if (submittedAnswers.length != questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please answer every question before submitting.',
          ),
        ),
      );

      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final Uri uri = Uri.parse(
        '$baseUrl/api/practice/submit',
      );

      debugPrint('SUBMIT URL: $uri');
      debugPrint(
        'SUBMIT ANSWERS: ${jsonEncode(submittedAnswers)}',
      );

      final response = await http
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer ${widget.token}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'session_id': sessionId,
              'answers': submittedAnswers,
            }),
          )
          .timeout(
            const Duration(seconds: 60),
          );

      debugPrint(
        'SUBMIT STATUS: ${response.statusCode}',
      );
      debugPrint(
        'SUBMIT BODY: ${response.body}',
      );

      final dynamic decoded = jsonDecode(
        response.body,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        String message = 'Failed to submit practice.';

        if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
        }

        throw Exception(message);
      }

      if (decoded is! Map) {
        throw Exception(
          'Invalid submission response.',
        );
      }

      final Map<String, dynamic> responseData =
          Map<String, dynamic>.from(decoded);

      final int score = int.tryParse(
            responseData['score']?.toString() ?? '0',
          ) ??
          0;

      final int totalQuestions = int.tryParse(
            responseData['total_questions']?.toString() ??
                questions.length.toString(),
          ) ??
          questions.length;

      final int xpEarned = int.tryParse(
            (responseData['xp_earned'] ?? responseData['exp_earned'] ?? 0)
                .toString(),
          ) ??
          0;

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            score: score,
            totalQuestions: totalQuestions,
            xpEarned: xpEarned,
            subject: widget.subject,
            topic: widget.topic,
            difficulty: widget.difficulty,
          ),
        ),
      );
    } on TimeoutException catch (error) {
      debugPrint('SUBMIT TIMEOUT: $error');

      if (!mounted) {
        return;
      }

      setState(() {
        isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Submitting took too long. Please try again.',
          ),
        ),
      );
    } catch (error) {
      debugPrint(
        'SUBMIT PRACTICE ERROR: $error',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        isSubmitting = false;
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

  void _showHint() {
    final String? hint = currentQuestion['hint']?.toString().trim();

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.lightbulb_rounded,
                color: Colors.amber,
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

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F5FF),
        elevation: 0,
        title: Text(widget.topic),
      ),
      body: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F5FF),
        elevation: 0,
        title: Text(widget.topic),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              Text(
                errorMessage ?? 'Failed to load practice questions.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _fetchQuestions,
                icon: const Icon(
                  Icons.refresh,
                ),
                label: const Text(
                  'Try Again',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoadingScreen();
    }

    if (errorMessage != null) {
      return _buildErrorScreen();
    }

    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.topic),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No active questions are available for this topic and difficulty.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
              ),
            ),
          ),
        ),
      );
    }

    final double progress = (currentQuestionIndex + 1) / questions.length;

    final String questionText =
        currentQuestion['question_text']?.toString() ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F5FF),
        elevation: 0,
        title: Text(widget.topic),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 620,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${widget.subject} • ${widget.difficulty}',
                        style: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${currentQuestionIndex + 1}/${questions.length}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        if (currentQuestion['diagram_type'] != null &&
                            currentQuestion['diagram_type']
                                .toString()
                                .trim()
                                .isNotEmpty) ...[
                          GeometryDiagram(
                            type: currentQuestion['diagram_type'].toString(),
                            labels: _diagramLabels(),
                          ),
                          const SizedBox(height: 16),
                        ],
                        const Text(
                          '+1 XP',
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          questionText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: ListView.builder(
                      itemCount: currentChoices.length,
                      itemBuilder: (
                        BuildContext context,
                        int index,
                      ) {
                        final Map<String, String> choice =
                            currentChoices[index];

                        return AnswerTile(
                          text: choice['text'] ?? '',
                          selected: selectedAnswerIndex == index,
                          onTap: () {
                            _selectAnswer(index);
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isSubmitting ? null : _showHint,
                          icon: const Icon(
                            Icons.lightbulb_outline_rounded,
                          ),
                          label: const Text('Hint'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed:
                                selectedAnswerIndex == null || isSubmitting
                                    ? null
                                    : _submitCurrentAnswer,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(
                                0xFFFF8540,
                              ),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  16,
                                ),
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Submit Answer',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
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
