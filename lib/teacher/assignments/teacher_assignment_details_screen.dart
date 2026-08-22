import 'package:flutter/material.dart';

import 'assignment_api.dart';
import 'teacher_assignment_form_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _primary = Color(0xFF245E68);
const Color _border = Color(0xFFE6E0D5);
const Color _muted = Color(0xFF6F6B68);

const Map<String, List<String>> _subjectTopics = {
  'Arithmetic': [
    'Basic Operations',
    'Fractions',
    'Decimals',
    'Ratios',
    'Percentages',
  ],
  'Algebra': [
    'Quadratic Functions — Modeling, Graphing, and Transformations',
    'Solving Quadratic Equations',
  ],
  'Geometry': [
    'Properties of Trapezoids and Kites',
    'Triangle Congruence, CPCTC, and Two-Column Proofs',
  ],
  'Math Literacy': [
    'Money & Finance',
    'Graphs & Charts',
    'Measurement',
    'Data Interpretation',
    'Time & Schedules',
  ],
};

class TeacherAssignmentFormScreen extends StatefulWidget {
  const TeacherAssignmentFormScreen({
    super.key,
    required this.token,
    this.classId,
    this.assignmentId,
  });

  final String token;
  final int? classId;
  final int? assignmentId;

  @override
  State<TeacherAssignmentFormScreen> createState() =>
      _TeacherAssignmentFormScreenState();
}

class _TeacherAssignmentFormScreenState
    extends State<TeacherAssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _instructions = TextEditingController();
  final _maxAttempts = TextEditingController(text: '1');
  late final AssignmentApi _api;

  bool _loading = false;
  bool _saving = false;
  int? _classId;
  String _subject = 'Arithmetic';
  String _topic = _subjectTopics['Arithmetic']!.first;
  String _difficulty = 'Easy';
  DateTime? _dueAt;
  final List<_QuestionDraft> _questions = [_QuestionDraft()];

  bool get _editing => widget.assignmentId != null;

  @override
  void initState() {
    super.initState();
    _api = AssignmentApi(widget.token);
    _classId = widget.classId;
    if (_editing) _loadAssignment();
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    _maxAttempts.dispose();
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  Future<void> _loadAssignment() async {
    setState(() => _loading = true);
    try {
      final data = await _api.getTeacherAssignment(widget.assignmentId!);
      final assignment = Map<String, dynamic>.from(data['assignment'] as Map);
      final loadedQuestions = (assignment['questions'] as List<dynamic>? ?? [])
          .map((item) => _QuestionDraft.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();
      if (!mounted) return;
      for (final question in _questions) {
        question.dispose();
      }
      setState(() {
        _title.text = assignment['title']?.toString() ?? '';
        _instructions.text = assignment['instructions']?.toString() ?? '';
        _maxAttempts.text = assignment['max_attempts']?.toString() ?? '1';
        _classId = int.tryParse('${assignment['class_id']}') ?? _classId;
        _subject = assignment['subject']?.toString() ?? 'Arithmetic';
        _topic = assignment['topic']?.toString() ??
            _subjectTopics[_subject]?.first ??
            '';
        _difficulty = assignment['difficulty']?.toString() ?? 'Easy';
        _dueAt = assignment['due_at'] == null
            ? null
            : DateTime.tryParse(assignment['due_at'].toString())?.toLocal();
        _questions
          ..clear()
          ..addAll(loadedQuestions.isEmpty
              ? <_QuestionDraft>[_QuestionDraft()]
              : loadedQuestions);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage(error.toString());
    }
  }

  Future<void> _pickDueDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _dueAt == null
          ? const TimeOfDay(hour: 23, minute: 59)
          : TimeOfDay.fromDateTime(_dueAt!),
    );
    if (time == null) return;
    setState(() {
      _dueAt =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _addQuestion() {
    setState(() => _questions.add(_QuestionDraft()));
  }

  void _removeQuestion(int index) {
    if (_questions.length == 1) {
      _showMessage('An assignment needs at least one question.');
      return;
    }
    final removed = _questions.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _save(String status) async {
    if (_classId == null) {
      _showMessage('No assigned class was found.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final body = <String, dynamic>{
      'class_id': _classId,
      'title': _title.text.trim(),
      'instructions': _instructions.text.trim(),
      'subject': _subject,
      'topic': _topic,
      'difficulty': _difficulty,
      'due_at': _dueAt?.toUtc().toIso8601String(),
      'status': status,
      'max_attempts': int.parse(_maxAttempts.text.trim()),
      'questions': _questions.map((question) => question.toJson()).toList(),
    };

    setState(() => _saving = true);
    try {
      if (_editing) {
        await _api.updateAssignment(widget.assignmentId!, body);
      } else {
        await _api.createAssignment(body);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'Published'
                ? 'Assignment published.'
                : 'Assignment saved as draft.',
          ),
        ),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(error.toString());
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: _background,
        title: Text(_editing ? 'Edit Assignment' : 'Add Assignment'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
                children: [
                  const Text(
                    'Assignment Details',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _title,
                    decoration: _decoration('Title'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _instructions,
                    decoration: _decoration('Instructions, optional'),
                    minLines: 3,
                    maxLines: 5,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _subject,
                    decoration: _decoration('Subject'),
                    items: _subjectTopics.keys
                        .map((subject) => DropdownMenuItem(
                              value: subject,
                              child: Text(subject),
                            ))
                        .toList(),
                    onChanged: (subject) {
                      if (subject == null) return;
                      setState(() {
                        _subject = subject;
                        _topic = _subjectTopics[subject]!.first;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _subjectTopics[_subject]!.contains(_topic)
                        ? _topic
                        : _subjectTopics[_subject]!.first,
                    isExpanded: true,
                    decoration: _decoration('Topic'),
                    items: _subjectTopics[_subject]!
                        .map((topic) => DropdownMenuItem(
                              value: topic,
                              child:
                                  Text(topic, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (topic) => setState(() => _topic = topic!),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _difficulty,
                          decoration: _decoration('Difficulty'),
                          items: const ['Easy', 'Medium', 'Hard']
                              .map((value) => DropdownMenuItem(
                                    value: value,
                                    child: Text(value),
                                  ))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _difficulty = value!),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _maxAttempts,
                          keyboardType: TextInputType.number,
                          decoration: _decoration('Max attempts'),
                          validator: (value) {
                            final count = int.tryParse(value?.trim() ?? '');
                            if (count == null || count < 1 || count > 10) {
                              return 'Use 1 to 10';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickDueDate,
                    borderRadius: BorderRadius.circular(16),
                    child: InputDecorator(
                      decoration: _decoration('Due date, optional').copyWith(
                        suffixIcon: _dueAt == null
                            ? const Icon(Icons.calendar_month_outlined)
                            : IconButton(
                                onPressed: () => setState(() => _dueAt = null),
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                      child: Text(
                        _dueAt == null
                            ? 'No due date'
                            : MaterialLocalizations.of(context)
                                .formatFullDate(_dueAt!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Questions',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addQuestion,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add Question'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(
                    _questions.length,
                    (index) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _QuestionEditor(
                        number: index + 1,
                        draft: _questions[index],
                        onRemove: () => _removeQuestion(index),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => _save('Draft'),
                  child: const Text('Save Draft'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : () => _save('Published'),
                  style: FilledButton.styleFrom(backgroundColor: _primary),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Publish'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

InputDecoration _decoration(String label) => InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _border),
      ),
    );

class _QuestionEditor extends StatelessWidget {
  const _QuestionEditor({
    required this.number,
    required this.draft,
    required this.onRemove,
  });

  final int number;
  final _QuestionDraft draft;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Question $number',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Remove question',
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          TextFormField(
            controller: draft.question,
            decoration: _decoration('Question'),
            minLines: 2,
            maxLines: 4,
            validator: _required,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: draft.optionA,
            decoration: _decoration('Option A'),
            validator: _required,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: draft.optionB,
            decoration: _decoration('Option B'),
            validator: _required,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: draft.optionC,
            decoration: _decoration('Option C'),
            validator: _required,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: draft.optionD,
            decoration: _decoration('Option D'),
            validator: _required,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: draft.correctOption,
                  decoration: _decoration('Correct answer'),
                  items: const ['A', 'B', 'C', 'D']
                      .map((value) => DropdownMenuItem(
                            value: value,
                            child: Text('Option $value'),
                          ))
                      .toList(),
                  onChanged: (value) => draft.correctOption = value ?? 'A',
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 110,
                child: TextFormField(
                  controller: draft.points,
                  keyboardType: TextInputType.number,
                  decoration: _decoration('Points'),
                  validator: (value) {
                    final points = int.tryParse(value?.trim() ?? '');
                    return points == null || points < 1 ? 'Required' : null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: draft.hint,
            decoration: _decoration('Hint, optional'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: draft.explanation,
            decoration: _decoration('Explanation, optional'),
            minLines: 2,
            maxLines: 3,
          ),
        ],
      ),
    );
  }
}

class _QuestionDraft {
  _QuestionDraft();

  factory _QuestionDraft.fromJson(Map<String, dynamic> json) {
    final draft = _QuestionDraft();
    draft.question.text = json['question_text']?.toString() ?? '';
    draft.optionA.text = json['option_a']?.toString() ?? '';
    draft.optionB.text = json['option_b']?.toString() ?? '';
    draft.optionC.text = json['option_c']?.toString() ?? '';
    draft.optionD.text = json['option_d']?.toString() ?? '';
    draft.correctOption = json['correct_option']?.toString() ?? 'A';
    draft.hint.text = json['hint']?.toString() ?? '';
    draft.explanation.text = json['explanation']?.toString() ?? '';
    draft.points.text = json['points']?.toString() ?? '1';
    return draft;
  }

  final question = TextEditingController();
  final optionA = TextEditingController();
  final optionB = TextEditingController();
  final optionC = TextEditingController();
  final optionD = TextEditingController();
  final hint = TextEditingController();
  final explanation = TextEditingController();
  final points = TextEditingController(text: '1');
  String correctOption = 'A';

  Map<String, dynamic> toJson() => {
        'question_text': question.text.trim(),
        'option_a': optionA.text.trim(),
        'option_b': optionB.text.trim(),
        'option_c': optionC.text.trim(),
        'option_d': optionD.text.trim(),
        'correct_option': correctOption,
        'hint': hint.text.trim(),
        'explanation': explanation.text.trim(),
        'points': int.parse(points.text.trim()),
      };

  void dispose() {
    question.dispose();
    optionA.dispose();
    optionB.dispose();
    optionC.dispose();
    optionD.dispose();
    hint.dispose();
    explanation.dispose();
    points.dispose();
  }
}

class TeacherAssignmentDetailsScreen extends StatefulWidget {
  const TeacherAssignmentDetailsScreen({
    super.key,
    required this.token,
    required this.assignmentId,
    this.classId,
  });

  final String token;
  final int assignmentId;
  final int? classId;

  @override
  State<TeacherAssignmentDetailsScreen> createState() =>
      _TeacherAssignmentDetailsScreenState();
}

class _TeacherAssignmentDetailsScreenState
    extends State<TeacherAssignmentDetailsScreen> {
  late final AssignmentApi _api;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _assignment;

  @override
  void initState() {
    super.initState();
    _api = AssignmentApi(widget.token);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getTeacherAssignment(widget.assignmentId);
      final assignment = Map<String, dynamic>.from(data['assignment'] as Map);
      if (!mounted) return;
      setState(() {
        _assignment = assignment;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherAssignmentFormScreen(
          token: widget.token,
          classId: widget.classId,
          assignmentId: widget.assignmentId,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _viewSubmissions() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherAssignmentSubmissionsScreen(
          token: widget.token,
          assignmentId: widget.assignmentId,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: _background,
        title: const Text('Assignment Details'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _DetailsMessage(
                  message: _error!,
                  onRetry: _load,
                )
              : _buildDetails(),
      bottomNavigationBar: _assignment == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _viewSubmissions,
                        icon: const Icon(Icons.people_outline_rounded),
                        label: const Text('Submissions'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _edit,
                        style: FilledButton.styleFrom(
                          backgroundColor: _primary,
                        ),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetails() {
    final assignment = _assignment!;
    final questions = (assignment['questions'] as List<dynamic>? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final status = assignment['status']?.toString() ?? 'Draft';

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
      children: [
        _DetailsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      assignment['title']?.toString() ?? 'Untitled Assignment',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _StatusLabel(status: status),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${assignment['subject'] ?? ''}  |  ${assignment['topic'] ?? ''}',
                style: const TextStyle(
                    color: _primary, fontWeight: FontWeight.w700),
              ),
              if ((assignment['instructions']?.toString() ?? '')
                  .isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  assignment['instructions'].toString(),
                  style: const TextStyle(color: _muted, height: 1.45),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _InfoItem(
                    icon: Icons.speed_rounded,
                    text: assignment['difficulty']?.toString() ?? 'Easy',
                  ),
                  _InfoItem(
                    icon: Icons.help_outline_rounded,
                    text: '${questions.length} questions',
                  ),
                  _InfoItem(
                    icon: Icons.repeat_rounded,
                    text: '${assignment['max_attempts'] ?? 1} attempts',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Questions',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        if (questions.isEmpty)
          const _DetailsCard(
            child: Text('No questions have been added.'),
          )
        else
          ...List.generate(
            questions.length,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DetailsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Question ${index + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      questions[index]['question_text']?.toString() ?? '',
                      style: const TextStyle(fontSize: 16, height: 1.35),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _border),
        ),
        child: child,
      );
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = status == 'Published' ? const Color(0xFF23855B) : _muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: _primary),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: _muted)),
        ],
      );
}

class _DetailsMessage extends StatelessWidget {
  const _DetailsMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 44, color: _muted),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
}
