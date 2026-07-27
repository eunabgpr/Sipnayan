import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'data/sample_questions.dart';
import 'models/question.dart';
import 'result_screen.dart';
import 'widgets/answer_tile.dart';

class QuestionScreen extends StatefulWidget {
  final int studentId;
  final String subject;
  final String topic;
  final String difficulty;

  const QuestionScreen({
    super.key,
    required this.studentId,
    required this.subject,
    required this.topic,
    required this.difficulty,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  late List<Question> questions;

  int currentQuestionIndex = 0;
  int? selectedAnswerIndex;
  bool answerSubmitted = false;
  bool isSavingResult = false;
  int score = 0;
  int xpEarned = 0;

  @override
  void initState() {
    super.initState();

    questions = arithmeticQuestionBank[widget.topic]?[widget.difficulty] ?? [];
  }

  Question get currentQuestion => questions[currentQuestionIndex];

  Future<bool> _savePracticeAttempt() async {
    try {
      final response = await http
          .post(
            Uri.parse(
              'http://10.0.2.2:3000/api/practice/attempts',
            ),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'student_id': widget.studentId,
              'topic': widget.topic,
              'difficulty': widget.difficulty,
              'score': score,
              'total_questions': questions.length,
              'exp_earned': xpEarned,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 201) {
        return true;
      }

      debugPrint(
        'Save attempt failed (${response.statusCode}): ${response.body}',
      );

      return false;
    } catch (error) {
      debugPrint('Save attempt error: $error');
      return false;
    }
  }

  void _selectAnswer(int index) {
    if (answerSubmitted) return;

    setState(() {
      selectedAnswerIndex = index;
    });
  }

  void _submitAnswer() {
    if (selectedAnswerIndex == null) return;

    final selectedAnswer = currentQuestion.answers[selectedAnswerIndex!];

    setState(() {
      answerSubmitted = true;

      if (selectedAnswer.isCorrect) {
        score++;
        xpEarned += currentQuestion.xp;
      }
    });

    _showFeedback(selectedAnswer.isCorrect);
  }

  void _showFeedback(bool isCorrect) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isCorrect
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: isCorrect ? Colors.green : Colors.red,
                    size: 34,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isCorrect ? 'Correct!' : 'Not quite',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                currentQuestion.explanation,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              if (isCorrect) ...[
                const SizedBox(height: 14),
                Text(
                  '+${currentQuestion.xp} XP',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);

                    await Future.delayed(
                      const Duration(milliseconds: 250),
                    );

                    if (!mounted) return;

                    _goToNextQuestion();
                  },
                  child: Text(
                    currentQuestionIndex == questions.length - 1
                        ? 'See Results'
                        : 'Next Question',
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
    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;
        selectedAnswerIndex = null;
        answerSubmitted = false;
      });
    } else {
      _showResults();
    }
  }

  void _showHint() {
    showDialog(
      context: context,
      builder: (context) {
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
          content: Text(currentQuestion.hint),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Got it'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showResults() async {
    if (isSavingResult) return;

    setState(() {
      isSavingResult = true;
    });

    final saved = await _savePracticeAttempt();

    if (!mounted) return;

    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Practice result could not be saved, but your score is still shown.',
          ),
        ),
      );
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          score: score,
          totalQuestions: questions.length,
          xpEarned: xpEarned,
          subject: widget.subject,
          topic: widget.topic,
          difficulty: widget.difficulty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.topic),
        ),
        body: const Center(
          child: Text(
            'No questions available for this topic yet.',
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }
    final progress = (currentQuestionIndex + 1) / questions.length;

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
            constraints: const BoxConstraints(maxWidth: 620),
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
                        Text(
                          '+${currentQuestion.xp} XP',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          currentQuestion.question,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: ListView.builder(
                      itemCount: currentQuestion.answers.length,
                      itemBuilder: (context, index) {
                        final answer = currentQuestion.answers[index];

                        return AnswerTile(
                          text: answer.text,
                          selected: selectedAnswerIndex == index,
                          onTap: () => _selectAnswer(index),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _showHint,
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
                                selectedAnswerIndex == null || answerSubmitted
                                    ? null
                                    : _submitAnswer,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF8540),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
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
