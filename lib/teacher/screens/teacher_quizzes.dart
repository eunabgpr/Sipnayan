import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'teacher_quiz_questions.dart';
import '/teacher/teacher_quiz_submissions.dart';

const Color quizBackground = Color(0xFFFBFAF5);
const Color quizSurface = Color(0xFFFFFFFF);
const Color quizBorder = Color(0xFFE6E0D5);

const Color quizPrimary = Color(0xFF245E68);
const Color quizSecondary = Color(0xFFF2A11F);
const Color quizRed = Color(0xFFB42335);

const Color quizText = Color(0xFF171717);
const Color quizMuted = Color(0xFF6F6B68);
const Color quizSoft = Color(0xFFF3EFE7);

class TeacherQuizzes extends StatefulWidget {
  final String token;
  final int? classId;

  const TeacherQuizzes({
    super.key,
    required this.token,
    this.classId,
  });

  @override
  State<TeacherQuizzes> createState() => _TeacherQuizzesState();
}

class _TeacherQuizzesState extends State<TeacherQuizzes> {
  bool _isLoading = true;
  String? _errorMessage;

  List<_TeacherQuiz> _quizzes = [];
  String _searchQuery = '';

  final TextEditingController _searchController = TextEditingController();

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  List<_TeacherQuiz> get _filteredQuizzes {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return _quizzes;
    }

    return _quizzes.where((quiz) {
      return quiz.title.toLowerCase().contains(query) ||
          quiz.subject.toLowerCase().contains(query) ||
          quiz.topic.toLowerCase().contains(query) ||
          quiz.difficulty.toLowerCase().contains(query) ||
          quiz.className.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchQuizzes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchQuizzes() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/api/teacher/quizzes',
      ).replace(
        queryParameters: {
          if (widget.classId != null) 'class_id': widget.classId.toString(),
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final dynamic decodedBody = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        throw Exception(
          message ?? 'Unable to load quizzes.',
        );
      }

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception(
          'Invalid quizzes response.',
        );
      }

      final rawQuizzes = decodedBody['quizzes'];

      if (rawQuizzes is! List) {
        throw Exception(
          'Quiz list is missing.',
        );
      }

      final quizzes = rawQuizzes.whereType<Map>().map((item) {
        final data = Map<String, dynamic>.from(item);

        return _TeacherQuiz(
          quizId: _toInt(data['quiz_id']),
          title: data['title']?.toString() ?? 'Untitled Quiz',
          description: data['description']?.toString() ?? '',
          subject: data['subject']?.toString() ?? 'Arithmetic',
          topic: data['topic']?.toString() ?? 'Basic Operations',
          difficulty: data['difficulty']?.toString() ?? 'Easy',
          classId: data['class_id'] == null ? null : _toInt(data['class_id']),
          className: data['class_name']?.toString() ?? 'All Classes',
          allowRetake: _toBool(
            data['allow_retake'],
          ),
          isActive: _toBool(
            data['is_active'],
          ),
          isAiGenerated: _toBool(
            data['is_ai_generated'],
          ),
          timeLimitMinutes: data['time_limit_minutes'] == null
              ? null
              : _toInt(
                  data['time_limit_minutes'],
                ),
          totalQuestions: _toInt(data['total_questions']),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _quizzes = quizzes;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');

        _isLoading = false;
      });
    }
  }

  int _toInt(
    dynamic value, {
    int defaultValue = 0,
  }) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        defaultValue;
  }

  bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;

    final normalized = value?.toString().toLowerCase();

    return normalized == 'true' || normalized == '1';
  }

  Future<void> _openQuizForm({
    _TeacherQuiz? quiz,
  }) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _QuizFormScreen(
          token: widget.token,
          classId: widget.classId,
          quiz: quiz,
        ),
      ),
    );

    if (changed == true) {
      await _fetchQuizzes();
    }
  }

  Future<void> _toggleQuizStatus(
    _TeacherQuiz quiz,
  ) async {
    try {
      final response = await http.put(
        Uri.parse(
          '$baseUrl/api/teacher/quizzes/${quiz.quizId}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'is_active': !quiz.isActive,
        }),
      );

      final dynamic decodedBody = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        throw Exception(
          message ?? 'Unable to update quiz status.',
        );
      }

      await _fetchQuizzes();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  Future<void> _deleteQuiz(
    _TeacherQuiz quiz,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Quiz'),
          content: Text(
            'Delete "${quiz.title}"?',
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
                  color: quizRed,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final response = await http.delete(
        Uri.parse(
          '$baseUrl/api/teacher/quizzes/${quiz.quizId}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final dynamic decodedBody = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        throw Exception(
          message ?? 'Unable to delete quiz.',
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decodedBody['message'] ?? 'Quiz removed.',
          ),
        ),
      );

      await _fetchQuizzes();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: quizBackground,
      appBar: AppBar(
        backgroundColor: quizBackground,
        surfaceTintColor: quizBackground,
        elevation: 0,
        title: const Text(
          'Quizzes',
          style: TextStyle(
            color: quizText,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh quizzes',
            onPressed: _isLoading ? null : _fetchQuizzes,
            icon: const Icon(
              Icons.refresh_rounded,
              color: quizPrimary,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: quizPrimary,
        foregroundColor: Colors.white,
        onPressed: () {
          _openQuizForm();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Quiz'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchQuizzes,
          color: quizPrimary,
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
            color: quizPrimary,
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return _QuizErrorState(
        message: _errorMessage!,
        onRetry: _fetchQuizzes,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSummaryCard(),
        const SizedBox(height: 16),
        _buildSearchField(),
        const SizedBox(height: 16),
        Text(
          '${_filteredQuizzes.length} quiz${_filteredQuizzes.length == 1 ? '' : 'zes'}',
          style: const TextStyle(
            color: quizText,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (_filteredQuizzes.isEmpty)
          const _EmptyQuizState()
        else
          for (final quiz in _filteredQuizzes) ...[
            _QuizCard(
              quiz: quiz,
              onEdit: () {
                _openQuizForm(quiz: quiz);
              },
              onToggleStatus: () {
                _toggleQuizStatus(quiz);
              },
              onDelete: () {
                _deleteQuiz(quiz);
              },
              onManageQuestions: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TeacherQuizQuestions(
                      token: widget.token,
                      quizId: quiz.quizId,
                      quizTitle: quiz.title,
                      subject: quiz.subject,
                      topic: quiz.topic,
                      difficulty: quiz.difficulty,
                    ),
                  ),
                );
              },
              onViewSubmissions: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TeacherQuizSubmissionsScreen(
                      token: widget.token,
                      quizId: quiz.quizId,
                      quizTitle: quiz.title,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildSummaryCard() {
    final activeCount = _quizzes.where((quiz) => quiz.isActive).length;

    final questionCount = _quizzes.fold<int>(
      0,
      (sum, quiz) => sum + quiz.totalQuestions,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: quizPrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryMetric(
              value: '${_quizzes.length}',
              label: 'Total Quizzes',
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryMetric(
              value: '$activeCount',
              label: 'Active',
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryMetric(
              value: '$questionCount',
              label: 'Questions',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Search by title, topic, or difficulty',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: quizPrimary,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },
                icon: const Icon(
                  Icons.close_rounded,
                ),
              ),
        filled: true,
        fillColor: quizSurface,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: quizBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: quizPrimary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _QuizFormScreen extends StatefulWidget {
  final String token;
  final int? classId;
  final _TeacherQuiz? quiz;

  const _QuizFormScreen({
    required this.token,
    required this.classId,
    this.quiz,
  });

  @override
  State<_QuizFormScreen> createState() => _QuizFormScreenState();
}

class _QuizFormScreenState extends State<_QuizFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _timeLimitController;

  final Map<String, List<String>> _subjectTopics = {
    'Arithmetic': [
      'Basic Operations',
      'Fractions',
      'Decimals',
      'Ratios',
      'Percentages',
    ],
    'Geometry': [
      'Basic Shapes',
      'Lines and Angles',
      'Triangles',
      'Triangle Congruence',
      'Properties of Trapezoids and Kites',
      'Perimeter',
      'Area',
      'Volume',
      'Coordinate Geometry',
    ],
    'Algebra': [
      'Variables and Expressions',
      'Linear Equations',
      'Inequalities',
      'Polynomials',
      'Factoring',
      'Quadratic Equations',
      'Quadratic Functions',
      'Functions',
    ],
    'Math Literacy': [
      'Money and Finance',
      'Graphs and Charts',
      'Measurement',
      'Data Interpretation',
      'Time and Schedules',
      'Word Problems',
    ],
  };

  String _subject = 'Arithmetic';
  String _topic = 'Basic Operations';
  String _difficulty = 'Easy';

  bool _allowRetake = true;
  bool _isActive = true;
  bool _isSaving = false;

  String get baseUrl {
    if (kIsWeb) {
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'http://10.0.2.2:3000';
  }

  bool get isEditing => widget.quiz != null;

  @override
  void initState() {
    super.initState();

    final quiz = widget.quiz;

    _titleController = TextEditingController(
      text: quiz?.title ?? '',
    );

    _descriptionController = TextEditingController(
      text: quiz?.description ?? '',
    );

    _timeLimitController = TextEditingController(
      text: quiz?.timeLimitMinutes?.toString() ?? '15',
    );

    _subject = quiz?.subject ?? 'Arithmetic';

    final availableTopics =
        _subjectTopics[_subject] ?? _subjectTopics['Arithmetic']!;

    final savedTopic = quiz?.topic;

    _topic = savedTopic != null && availableTopics.contains(savedTopic)
        ? savedTopic
        : availableTopics.first;

    _difficulty = quiz?.difficulty ?? 'Easy';
    _allowRetake = quiz?.allowRetake ?? true;
    _isActive = quiz?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _timeLimitController.dispose();
    super.dispose();
  }

  Future<void> _saveQuiz() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final body = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'subject': _subject,
        'topic': _topic,
        'difficulty': _difficulty,
        'class_id': widget.quiz?.classId ?? widget.classId,
        'allow_retake': _allowRetake,
        'is_active': _isActive,
        'time_limit_minutes': int.parse(
          _timeLimitController.text.trim(),
        ),
      };

      final Uri uri;
      final http.Response response;

      if (isEditing) {
        uri = Uri.parse(
          '$baseUrl/api/teacher/quizzes/${widget.quiz!.quizId}',
        );

        response = await http.put(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${widget.token}',
          },
          body: jsonEncode(body),
        );
      } else {
        uri = Uri.parse(
          '$baseUrl/api/teacher/quizzes',
        );

        response = await http.post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${widget.token}',
          },
          body: jsonEncode(body),
        );
      }

      final dynamic decodedBody = jsonDecode(response.body);

      final expectedStatus = isEditing ? 200 : 201;

      if (response.statusCode != expectedStatus) {
        final message =
            decodedBody is Map<String, dynamic> ? decodedBody['message'] : null;

        throw Exception(
          message ?? 'Unable to save quiz.',
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: quizBackground,
      appBar: AppBar(
        backgroundColor: quizBackground,
        surfaceTintColor: quizBackground,
        title: Text(
          isEditing ? 'Edit Quiz' : 'Create Quiz',
          style: const TextStyle(
            color: quizText,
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
                maxWidth: 620,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Quiz title',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Quiz title is required.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descriptionController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        prefixIcon: Icon(
                          Icons.description_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _subject,
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        prefixIcon: Icon(
                          Icons.school_outlined,
                        ),
                      ),
                      items: _subjectTopics.keys.map(
                        (subject) {
                          return DropdownMenuItem<String>(
                            value: subject,
                            child: Text(subject),
                          );
                        },
                      ).toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }

                        setState(() {
                          _subject = value;
                          _topic = _subjectTopics[value]!.first;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _topic,
                      decoration: const InputDecoration(
                        labelText: 'Topic',
                        prefixIcon: Icon(
                          Icons.menu_book_rounded,
                        ),
                      ),
                      items: _subjectTopics[_subject]!.map(
                        (topic) {
                          return DropdownMenuItem<String>(
                            value: topic,
                            child: Text(topic),
                          );
                        },
                      ).toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }

                        setState(() {
                          _topic = value;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _timeLimitController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Time limit in minutes',
                        prefixIcon: Icon(
                          Icons.timer_outlined,
                        ),
                      ),
                      validator: (value) {
                        final parsed = int.tryParse(
                          value?.trim() ?? '',
                        );

                        if (parsed == null || parsed <= 0 || parsed > 300) {
                          return 'Enter a value from 1 to 300.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow retake'),
                      value: _allowRetake,
                      activeColor: quizPrimary,
                      onChanged: (value) {
                        setState(() {
                          _allowRetake = value;
                        });
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Publish quiz'),
                      subtitle: const Text(
                        'Students can see active quizzes.',
                      ),
                      value: _isActive,
                      activeColor: quizPrimary,
                      onChanged: (value) {
                        setState(() {
                          _isActive = value;
                        });
                      },
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : _saveQuiz,
                        style: FilledButton.styleFrom(
                          backgroundColor: quizPrimary,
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
                          isEditing ? 'Save Changes' : 'Create Quiz',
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
}

class _TeacherQuiz {
  final int quizId;
  final String title;
  final String description;
  final String subject;
  final String topic;
  final String difficulty;
  final int? classId;
  final String className;
  final bool allowRetake;
  final bool isActive;
  final bool isAiGenerated;
  final int? timeLimitMinutes;
  final int totalQuestions;

  const _TeacherQuiz({
    required this.quizId,
    required this.title,
    required this.description,
    required this.subject,
    required this.topic,
    required this.difficulty,
    required this.classId,
    required this.className,
    required this.allowRetake,
    required this.isActive,
    required this.isAiGenerated,
    required this.timeLimitMinutes,
    required this.totalQuestions,
  });
}

class _QuizCard extends StatelessWidget {
  final _TeacherQuiz quiz;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;
  final VoidCallback onManageQuestions;
  final VoidCallback onViewSubmissions;

  const _QuizCard({
    required this.quiz,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
    required this.onManageQuestions,
    required this.onViewSubmissions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: quizSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: quizBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: quizSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.quiz_outlined,
                  color: quizPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      style: const TextStyle(
                        color: quizText,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${quiz.subject} • ${quiz.topic} • ${quiz.difficulty}',
                      style: const TextStyle(
                        color: quizMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit();
                      break;
                    case 'status':
                      onToggleStatus();
                      break;
                    case 'delete':
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit'),
                  ),
                  PopupMenuItem(
                    value: 'status',
                    child: Text(
                      quiz.isActive ? 'Deactivate' : 'Activate',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(
                        color: quizRed,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (quiz.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              quiz.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: quizMuted,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _QuizChip(
                icon: Icons.class_outlined,
                text: quiz.className,
              ),
              _QuizChip(
                icon: Icons.help_outline_rounded,
                text:
                    '${quiz.totalQuestions} question${quiz.totalQuestions == 1 ? '' : 's'}',
              ),
              _QuizChip(
                icon: Icons.timer_outlined,
                text: quiz.timeLimitMinutes == null
                    ? 'No time limit'
                    : '${quiz.timeLimitMinutes} min',
              ),
              _QuizChip(
                icon: quiz.isActive
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                text: quiz.isActive ? 'Published' : 'Hidden',
                color: quiz.isActive ? quizPrimary : quizRed,
              ),
              if (quiz.allowRetake)
                const _QuizChip(
                  icon: Icons.replay_rounded,
                  text: 'Retake allowed',
                  color: quizSecondary,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onManageQuestions,
                  style: FilledButton.styleFrom(
                    backgroundColor: quizPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(
                    Icons.menu_book_rounded,
                  ),
                  label: const Text(
                    'Manage Questions',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onViewSubmissions,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: quizPrimary,
                    side: const BorderSide(
                      color: quizPrimary,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(
                    Icons.assignment_turned_in_rounded,
                  ),
                  label: const Text(
                    'View Student Answers',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuizChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _QuizChip({
    required this.icon,
    required this.text,
    this.color = quizMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: quizSoft,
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

class _SummaryMetric extends StatelessWidget {
  final String value;
  final String label;

  const _SummaryMetric({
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

class _SummaryDivider extends StatelessWidget {
  const _SummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 42,
      color: Colors.white.withOpacity(0.18),
    );
  }
}

class _EmptyQuizState extends StatelessWidget {
  const _EmptyQuizState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: quizSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: quizBorder,
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 48,
            color: quizMuted,
          ),
          SizedBox(height: 10),
          Text(
            'No quizzes found',
            style: TextStyle(
              color: quizText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Create your first quiz using the button below.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: quizMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _QuizErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: quizSurface,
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
            color: quizRed,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load quizzes',
            style: TextStyle(
              color: quizText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: quizMuted,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: quizPrimary,
            ),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
