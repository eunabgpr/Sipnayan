import 'answer.dart';

class Question {
  final int id;
  final String question;
  final List<Answer> answers;
  final String hint;
  final String explanation;
  final int xp;

  const Question({
    required this.id,
    required this.question,
    required this.answers,
    required this.hint,
    required this.explanation,
    required this.xp,
  });
}
