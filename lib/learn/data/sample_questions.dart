import '../models/answer.dart';
import '../models/question.dart';

final List<Question> basicOperationsEasy = [
  const Question(
    id: 1,
    question: 'What is 18 + 24?',
    hint: 'Add the tens first, then the ones.',
    explanation: '18 + 20 = 38, then 38 + 4 = 42.',
    xp: 10,
    answers: [
      Answer(text: '32'),
      Answer(text: '42', isCorrect: true),
      Answer(text: '46'),
      Answer(text: '48'),
    ],
  ),
  const Question(
    id: 1,
    question: 'What is 18 + 24?',
    hint: 'Add the tens first, then the ones.',
    explanation: '18 + 20 = 38, then 38 + 4 = 42.',
    xp: 10,
    answers: [
      Answer(text: '32'),
      Answer(text: '42', isCorrect: true),
      Answer(text: '46'),
      Answer(text: '48'),
    ],
  ),
  const Question(
    id: 16,
    question: 'What is 45 - 17?',
    hint: 'Subtract 10 first, then subtract 7.',
    explanation: '45 - 10 = 35, then 35 - 7 = 28.',
    xp: 10,
    answers: [
      Answer(text: '26'),
      Answer(text: '27'),
      Answer(text: '28', isCorrect: true),
      Answer(text: '29'),
    ],
  ),
  const Question(
    id: 17,
    question: 'What is 6 × 7?',
    hint: 'Think of six groups of seven.',
    explanation: '6 × 7 = 42.',
    xp: 10,
    answers: [
      Answer(text: '36'),
      Answer(text: '40'),
      Answer(text: '42', isCorrect: true),
      Answer(text: '48'),
    ],
  ),
  const Question(
    id: 18,
    question: 'What is 36 ÷ 6?',
    hint: 'Ask how many groups of 6 are in 36.',
    explanation: '36 ÷ 6 = 6.',
    xp: 10,
    answers: [
      Answer(text: '5'),
      Answer(text: '6', isCorrect: true),
      Answer(text: '7'),
      Answer(text: '8'),
    ],
  ),
  const Question(
    id: 19,
    question: 'What is 14 + 9?',
    hint: 'Add 10, then subtract 1.',
    explanation: '14 + 10 = 24, then 24 - 1 = 23.',
    xp: 10,
    answers: [
      Answer(text: '21'),
      Answer(text: '22'),
      Answer(text: '23', isCorrect: true),
      Answer(text: '24'),
    ],
  ),
];

final List<Question> basicOperationsMedium = [
  const Question(
    id: 2,
    question: 'What is 125 + 278?',
    hint: 'Add each place value carefully.',
    explanation: '125 + 278 = 403.',
    xp: 15,
    answers: [
      Answer(text: '393'),
      Answer(text: '403', isCorrect: true),
      Answer(text: '413'),
      Answer(text: '423'),
    ],
  ),
];

final List<Question> basicOperationsHard = [
  const Question(
    id: 3,
    question: 'What is 48 × 17?',
    hint: 'Multiply 48 by 10 and 7 separately.',
    explanation: '48 × 10 = 480 and 48 × 7 = 336. Their sum is 816.',
    xp: 20,
    answers: [
      Answer(text: '716'),
      Answer(text: '768'),
      Answer(text: '816', isCorrect: true),
      Answer(text: '826'),
    ],
  ),
];

final List<Question> fractionsEasy = [
  const Question(
    id: 4,
    question: 'What is 1/2 + 1/4?',
    hint: 'Use the same denominator.',
    explanation: '1/2 = 2/4, so 2/4 + 1/4 = 3/4.',
    xp: 10,
    answers: [
      Answer(text: '1/4'),
      Answer(text: '2/4'),
      Answer(text: '3/4', isCorrect: true),
      Answer(text: '4/4'),
    ],
  ),
];
final List<Question> fractionsMedium = [
  const Question(
    id: 5,
    question: 'What is 3/4 + 2/3?',
    hint: 'Find the least common denominator of 4 and 3.',
    explanation:
        'The least common denominator is 12. 3/4 = 9/12 and 2/3 = 8/12, so the answer is 17/12 or 1 5/12.',
    xp: 15,
    answers: [
      Answer(text: '5/7'),
      Answer(text: '11/12'),
      Answer(text: '17/12', isCorrect: true),
      Answer(text: '6/12'),
    ],
  ),
];

final List<Question> fractionsHard = [
  const Question(
    id: 6,
    question: 'What is 5/6 ÷ 3/4?',
    hint:
        'Keep the first fraction, change division to multiplication, and flip the second fraction.',
    explanation:
        '5/6 ÷ 3/4 becomes 5/6 × 4/3 = 20/18, which simplifies to 10/9 or 1 1/9.',
    xp: 20,
    answers: [
      Answer(text: '5/8'),
      Answer(text: '10/9', isCorrect: true),
      Answer(text: '15/24'),
      Answer(text: '9/10'),
    ],
  ),
];

final List<Question> decimalsEasy = [
  const Question(
    id: 7,
    question: 'What is 2.5 + 1.3?',
    hint: 'Line up the decimal points.',
    explanation: '2.5 + 1.3 = 3.8.',
    xp: 10,
    answers: [
      Answer(text: '3.6'),
      Answer(text: '3.7'),
      Answer(text: '3.8', isCorrect: true),
      Answer(text: '3.9'),
    ],
  ),
];

final List<Question> decimalsMedium = [
  const Question(
    id: 8,
    question: 'What is 12.75 - 4.68?',
    hint: 'Line up the decimal points before subtracting.',
    explanation: '12.75 - 4.68 = 8.07.',
    xp: 15,
    answers: [
      Answer(text: '7.97'),
      Answer(text: '8.07', isCorrect: true),
      Answer(text: '8.17'),
      Answer(text: '9.07'),
    ],
  ),
];

final List<Question> decimalsHard = [
  const Question(
    id: 9,
    question: 'What is 3.6 × 2.5?',
    hint: 'Multiply without decimals first, then place the decimal point.',
    explanation:
        '36 × 25 = 900. Since there are two decimal places in total, the answer is 9.0.',
    xp: 20,
    answers: [
      Answer(text: '8.0'),
      Answer(text: '8.5'),
      Answer(text: '9.0', isCorrect: true),
      Answer(text: '9.5'),
    ],
  ),
];

final List<Question> ratiosEasy = [
  const Question(
    id: 10,
    question: 'Simplify the ratio 8:12.',
    hint: 'Divide both numbers by their greatest common factor.',
    explanation: 'The greatest common factor is 4, so 8:12 becomes 2:3.',
    xp: 10,
    answers: [
      Answer(text: '1:2'),
      Answer(text: '2:3', isCorrect: true),
      Answer(text: '3:4'),
      Answer(text: '4:5'),
    ],
  ),
];

final List<Question> ratiosMedium = [
  const Question(
    id: 11,
    question:
        'If the ratio of boys to girls is 3:5 and there are 15 boys, how many girls are there?',
    hint: 'Find how many times 3 becomes 15.',
    explanation: '3 × 5 = 15, so 5 × 5 = 25 girls.',
    xp: 15,
    answers: [
      Answer(text: '20'),
      Answer(text: '25', isCorrect: true),
      Answer(text: '30'),
      Answer(text: '35'),
    ],
  ),
];

final List<Question> ratiosHard = [
  const Question(
    id: 12,
    question: 'Divide 84 in the ratio 3:4.',
    hint: 'Add the ratio parts first.',
    explanation:
        '3 + 4 = 7 parts. Each part is 84 ÷ 7 = 12, so the two amounts are 36 and 48.',
    xp: 20,
    answers: [
      Answer(text: '24 and 60'),
      Answer(text: '30 and 54'),
      Answer(text: '36 and 48', isCorrect: true),
      Answer(text: '42 and 42'),
    ],
  ),
];

final List<Question> percentagesEasy = [
  const Question(
    id: 13,
    question: 'What is 25% of 80?',
    hint: 'Convert 25% to 0.25, then multiply.',
    explanation: '0.25 × 80 = 20.',
    xp: 10,
    answers: [
      Answer(text: '15'),
      Answer(text: '20', isCorrect: true),
      Answer(text: '25'),
      Answer(text: '30'),
    ],
  ),
];

final List<Question> percentagesMedium = [
  const Question(
    id: 14,
    question: 'What percentage of 60 is 18?',
    hint: 'Divide 18 by 60, then multiply by 100.',
    explanation: '18 ÷ 60 = 0.3, and 0.3 × 100 = 30%.',
    xp: 15,
    answers: [
      Answer(text: '20%'),
      Answer(text: '25%'),
      Answer(text: '30%', isCorrect: true),
      Answer(text: '35%'),
    ],
  ),
];

final List<Question> percentagesHard = [
  const Question(
    id: 15,
    question:
        'A price increases from 200 to 250. What is the percentage increase?',
    hint: 'Find the increase first, then divide it by the original value.',
    explanation: 'The increase is 50. Then 50 ÷ 200 × 100 = 25%.',
    xp: 20,
    answers: [
      Answer(text: '20%'),
      Answer(text: '25%', isCorrect: true),
      Answer(text: '30%'),
      Answer(text: '50%'),
    ],
  ),
];

final Map<String, Map<String, List<Question>>> arithmeticQuestionBank = {
  'Basic Operations': {
    'Easy': basicOperationsEasy,
    'Medium': basicOperationsMedium,
    'Hard': basicOperationsHard,
  },
  'Fractions': {
    'Easy': fractionsEasy,
    'Medium': fractionsMedium,
    'Hard': fractionsHard,
  },
  'Decimals': {
    'Easy': decimalsEasy,
    'Medium': decimalsMedium,
    'Hard': decimalsHard,
  },
  'Ratios': {
    'Easy': ratiosEasy,
    'Medium': ratiosMedium,
    'Hard': ratiosHard,
  },
  'Percentages': {
    'Easy': percentagesEasy,
    'Medium': percentagesMedium,
    'Hard': percentagesHard,
  },
};
