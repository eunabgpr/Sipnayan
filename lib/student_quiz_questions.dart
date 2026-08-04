import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StudentQuizQuestionsScreen extends StatefulWidget {
  const StudentQuizQuestionsScreen({
    super.key,
    required this.token,
    required this.quizId,
    required this.title,
  });

  final String token;
  final int quizId;
  final String title;

  @override
  State<StudentQuizQuestionsScreen> createState() =>
      _StudentQuizQuestionsScreenState();
}

class _StudentQuizQuestionsScreenState
    extends State<StudentQuizQuestionsScreen> {
  static const Color backgroundColor = Color(0xFFFBFAF5);
  static const Color primaryTeal = Color(0xFF286772);
  static const Color primaryOrange = Color(0xFFFF8C42);
  static const Color darkText = Color(0xFF202024);
  static const Color mutedText = Color(0xFF6B7280);
  static const Color softBorder = Color(0xFFE8E1D6);

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;

  Map<String, dynamic>? quiz;
  List<Map<String, dynamic>> questions = [];

  int currentIndex = 0;

  final Map<int, String> selectedAnswers = {};

  Map<String, dynamic> get currentQuestion {
    return questions[currentIndex];
  }

  @override
  void initState() {
    super.initState();
    _fetchQuizQuestions();
  }

  Future<void> _fetchQuizQuestions() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      quiz = null;
      questions = [];
      currentIndex = 0;
      selectedAnswers.clear();
    });

    try {
      final Uri uri = Uri.parse(
        '$baseUrl/api/quizzes/${widget.quizId}/questions',
      );

      debugPrint('QUIZ QUESTIONS URL: $uri');

      final http.Response response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      ).timeout(
        const Duration(seconds: 30),
      );

      debugPrint(
        'QUIZ QUESTIONS STATUS: ${response.statusCode}',
      );

      debugPrint(
        'QUIZ QUESTIONS BODY: ${response.body}',
      );

      final dynamic decoded = jsonDecode(
        response.body,
      );

      if (response.statusCode != 200) {
        String message = 'Failed to load quiz questions.';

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

      final dynamic quizData = decoded['quiz'];
      final dynamic questionData = decoded['questions'];

      if (quizData is! Map) {
        throw Exception(
          'Quiz information was not found.',
        );
      }

      if (questionData is! List) {
        throw Exception(
          'Quiz questions were not found.',
        );
      }

      final List<Map<String, dynamic>> loadedQuestions =
          questionData.map<Map<String, dynamic>>(
        (dynamic item) {
          if (item is! Map) {
            throw Exception(
              'A quiz question has an invalid format.',
            );
          }

          return Map<String, dynamic>.from(item);
        },
      ).toList();

      if (loadedQuestions.isEmpty) {
        throw Exception(
          'This quiz has no questions.',
        );
      }

      if (!mounted) {
        return;
      }

      setState(() {
        quiz = Map<String, dynamic>.from(quizData);
        questions = loadedQuestions;
        currentIndex = 0;
        isLoading = false;
        errorMessage = null;
      });
    } on TimeoutException {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage =
            'The request timed out. Make sure the backend is running.';
      });
    } on FormatException {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = 'The server returned an invalid response.';
      });
    } catch (error) {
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

  int? _questionId(
    Map<String, dynamic> question,
  ) {
    return int.tryParse(
      question['question_id']?.toString() ?? '',
    );
  }

  List<Map<String, String>> _choices(
    Map<String, dynamic> question,
  ) {
    return [
      {
        'option': 'A',
        'text': question['option_a']?.toString() ?? '',
      },
      {
        'option': 'B',
        'text': question['option_b']?.toString() ?? '',
      },
      {
        'option': 'C',
        'text': question['option_c']?.toString() ?? '',
      },
      {
        'option': 'D',
        'text': question['option_d']?.toString() ?? '',
      },
    ];
  }

  void _selectAnswer(String option) {
    final int? questionId = _questionId(
      currentQuestion,
    );

    if (questionId == null || isSubmitting) {
      return;
    }

    setState(() {
      selectedAnswers[questionId] = option;
    });
  }

  void _goPrevious() {
    if (currentIndex <= 0) {
      return;
    }

    setState(() {
      currentIndex--;
    });
  }

  void _goNext() {
    if (currentIndex >= questions.length - 1) {
      return;
    }

    setState(() {
      currentIndex++;
    });
  }

  Future<void> _confirmSubmit() async {
    if (selectedAnswers.length != questions.length) {
      final int unanswered = questions.length - selectedAnswers.length;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please answer all questions. $unanswered remaining.',
          ),
        ),
      );

      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (
        BuildContext dialogContext,
      ) {
        return AlertDialog(
          title: const Text(
            'Submit quiz?',
          ),
          content: const Text(
            'You will not see the correct answers or score until your teacher reviews and returns this quiz.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Cancel',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryTeal,
                foregroundColor: Colors.white,
              ),
              child: const Text(
                'Submit',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _submitQuiz();
    }
  }

  Future<void> _submitQuiz() async {
    if (isSubmitting) {
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final Uri uri = Uri.parse(
        '$baseUrl/api/quizzes/${widget.quizId}/submit',
      );

      final List<Map<String, dynamic>> answers =
          questions.map<Map<String, dynamic>>(
        (Map<String, dynamic> question) {
          final int? questionId = _questionId(
            question,
          );

          if (questionId == null) {
            throw Exception(
              'One question has an invalid ID.',
            );
          }

          final String? selectedAnswer = selectedAnswers[questionId];

          if (selectedAnswer == null) {
            throw Exception(
              'Please answer every question before submitting.',
            );
          }

          return {
            'question_id': questionId,
            'selected_answer': selectedAnswer,
          };
        },
      ).toList();

      debugPrint(
        'QUIZ SUBMIT BODY: ${jsonEncode(answers)}',
      );

      final http.Response response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${widget.token}',
            },
            body: jsonEncode({
              'answers': answers,
            }),
          )
          .timeout(
            const Duration(seconds: 30),
          );

      debugPrint(
        'QUIZ SUBMIT STATUS: ${response.statusCode}',
      );

      debugPrint(
        'QUIZ SUBMIT RESPONSE: ${response.body}',
      );

      final dynamic decoded = jsonDecode(
        response.body,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        String message = 'Failed to submit quiz.';

        if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
        }

        throw Exception(message);
      }

      if (!mounted) {
        return;
      }

      await _showSubmittedScreen();
    } on TimeoutException {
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

  Future<void> _showSubmittedScreen() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (
        BuildContext dialogContext,
      ) {
        return AlertDialog(
          contentPadding: const EdgeInsets.all(28),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3F1),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: primaryTeal,
                  size: 42,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Quiz Submitted',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your answers were sent to your teacher. You will be able to view your score and feedback after the quiz is returned.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: mutedText,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                    Navigator.pop(
                      context,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryTeal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        14,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Back to Quizzes',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoading() {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: Text(
          widget.title,
        ),
      ),
      body: const Center(
        child: CircularProgressIndicator(
          color: primaryTeal,
        ),
      ),
    );
  }

  Widget _buildError() {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: Text(
          widget.title,
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 62,
                color: Color(0xFFEF4444),
              ),
              const SizedBox(height: 16),
              Text(
                errorMessage ?? 'Unable to load quiz.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: mutedText,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _fetchQuizQuestions,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryTeal,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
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
      return _buildLoading();
    }

    if (errorMessage != null) {
      return _buildError();
    }

    if (questions.isEmpty) {
      return _buildError();
    }

    final double progress = (currentIndex + 1) / questions.length;

    final int? questionId = _questionId(currentQuestion);

    final String? selectedOption =
        questionId == null ? null : selectedAnswers[questionId];

    final List<Map<String, String>> choices = _choices(currentQuestion);

    final String teacherName =
        quiz?['teacher_name']?.toString() ?? 'Your teacher';

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: Text(
          quiz?['title']?.toString() ?? widget.title,
          style: const TextStyle(
            color: darkText,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 680,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                16,
                20,
                20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Assigned by $teacherName',
                          style: const TextStyle(
                            color: mutedText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${currentIndex + 1}/${questions.length}',
                        style: const TextStyle(
                          color: primaryTeal,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(
                      999,
                    ),
                    backgroundColor: const Color(
                      0xFFE7E1D6,
                    ),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      primaryTeal,
                    ),
                  ),
                  const SizedBox(
                    height: 24,
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: softBorder,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                            0.04,
                          ),
                          blurRadius: 16,
                          offset: const Offset(
                            0,
                            8,
                          ),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Question ${currentIndex + 1}',
                          style: const TextStyle(
                            color: primaryOrange,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(
                          height: 10,
                        ),
                        Text(
                          currentQuestion['question_text']?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: darkText,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 18,
                  ),
                  Expanded(
                    child: ListView.separated(
                      itemCount: choices.length,
                      separatorBuilder: (_, __) => const SizedBox(
                        height: 12,
                      ),
                      itemBuilder: (
                        BuildContext context,
                        int index,
                      ) {
                        final Map<String, String> choice = choices[index];

                        final String option = choice['option'] ?? '';

                        final bool selected = selectedOption == option;

                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: isSubmitting
                                ? null
                                : () {
                                    _selectAnswer(
                                      option,
                                    );
                                  },
                            borderRadius: BorderRadius.circular(
                              18,
                            ),
                            child: Ink(
                              padding: const EdgeInsets.all(
                                16,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(
                                        0xFFEAF5F4,
                                      )
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(
                                  18,
                                ),
                                border: Border.all(
                                  color: selected ? primaryTeal : softBorder,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? primaryTeal
                                          : const Color(
                                              0xFFF4F0E8,
                                            ),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      option,
                                      style: TextStyle(
                                        color:
                                            selected ? Colors.white : darkText,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 14,
                                  ),
                                  Expanded(
                                    child: Text(
                                      choice['text'] ?? '',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: darkText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: primaryTeal,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(
                    height: 14,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: currentIndex == 0 || isSubmitting
                              ? null
                              : _goPrevious,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryTeal,
                            side: const BorderSide(
                              color: primaryTeal,
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                14,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Previous',
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: 12,
                      ),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : currentIndex == questions.length - 1
                                  ? _confirmSubmit
                                  : _goNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                14,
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
                              : Text(
                                  currentIndex == questions.length - 1
                                      ? 'Submit Quiz'
                                      : 'Next',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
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
