import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'teacher_reviewer_form_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Color(0xFFFFFFFF);
const Color _primary = Color(0xFF245E68);
const Color _orange = Color(0xFFF57C32);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);

const Map<String, List<String>> reviewerTopics = {
  'Arithmetic': [
    'Basic Operations',
    'Fractions',
    'Decimals',
    'Ratios',
    'Percentages',
  ],
  'Algebra': [
    'Variables & Expressions',
    'Linear Equations',
    'Inequalities',
    'Quadratics',
    'Functions',
  ],
  'Geometry': [
    'Basic Shapes',
    'Angles',
    'Perimeter',
    'Area',
    'Volume',
    'Coordinate Geometry',
  ],
  'Math Literacy': [
    'Money & Finance',
    'Graphs & Charts',
    'Measurement',
    'Data Interpretation',
    'Time & Schedules',
  ],
};

class TeacherReviewerListScreen extends StatefulWidget {
  const TeacherReviewerListScreen({
    super.key,
    required this.token,
    this.initialClassId,
  });

  final String token;
  final int? initialClassId;

  @override
  State<TeacherReviewerListScreen> createState() =>
      _TeacherReviewerListScreenState();
}

class _TeacherReviewerListScreenState
    extends State<TeacherReviewerListScreen> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _reviewers = [];
  int? _selectedClassId;
  String? _selectedSubject;
  String? _selectedTopic;

  @override
  void initState() {
    super.initState();
    _loadScreen();
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.body.trim().isEmpty) return {};

    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  Future<void> _loadScreen() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/teacher/classes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );
      final data = _decode(response);

      if (response.statusCode != 200) {
        throw Exception(
          data['message']?.toString() ?? 'Failed to retrieve classes.',
        );
      }

      final rawClasses = data['classes'];
      final classes = rawClasses is List
          ? rawClasses
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
          : <Map<String, dynamic>>[];

      int? selectedClassId;
      final hasInitialClass = classes.any(
        (item) => _toInt(item['class_id']) == widget.initialClassId,
      );

      if (hasInitialClass) {
        selectedClassId = widget.initialClassId;
      } else if (classes.isNotEmpty) {
        selectedClassId = _toInt(classes.first['class_id']);
      }

      if (!mounted) return;

      setState(() {
        _classes = classes;
        _selectedClassId = selectedClassId;
      });

      if (selectedClassId != null) {
        await _fetchReviewers(showLoader: false);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchReviewers({bool showLoader = true}) async {
    final classId = _selectedClassId;
    if (classId == null) return;

    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final query = <String, String>{
        'class_id': classId.toString(),
      };

      if (_selectedSubject != null) {
        query['subject'] = _selectedSubject!;
      }
      if (_selectedTopic != null) {
        query['topic'] = _selectedTopic!;
      }

      final uri = Uri.parse('$baseUrl/api/reviewers').replace(
        queryParameters: query,
      );
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );
      final data = _decode(response);

      if (response.statusCode != 200) {
        throw Exception(
          data['message']?.toString() ?? 'Failed to retrieve review notes.',
        );
      }

      final rawReviewers = data['reviewers'];
      final reviewers = rawReviewers is List
          ? rawReviewers
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
          : <Map<String, dynamic>>[];

      if (!mounted) return;
      setState(() {
        _reviewers = reviewers;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (showLoader && mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _classLabel(Map<String, dynamic> item) {
    return '${item['grade_level'] ?? ''} • ${item['section'] ?? ''} '
        '(${item['school_year'] ?? ''})';
  }

  Future<void> _openForm([Map<String, dynamic>? reviewer]) async {
    if (_classes.isEmpty) return;

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherReviewerFormScreen(
          token: widget.token,
          classes: _classes,
          initialClassId: _selectedClassId,
          reviewer: reviewer,
        ),
      ),
    );

    if (changed == true && mounted) {
      await _fetchReviewers();
    }
  }

  Future<void> _deleteReviewer(Map<String, dynamic> reviewer) async {
    final reviewerId = _toInt(reviewer['reviewer_id']);
    if (reviewerId == null || _isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Review Notes'),
        content: Text(
          'Delete "${reviewer['title'] ?? 'this reviewer'}" and its images?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/reviewers/$reviewerId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );
      final data = _decode(response);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _reviewers.removeWhere(
            (item) => _toInt(item['reviewer_id']) == reviewerId,
          );
        });
        _showMessage('Review notes deleted successfully.');
      } else {
        _showMessage(
          data['message']?.toString() ?? 'Failed to delete review notes.',
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not connect to the server.', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : null,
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
        foregroundColor: _text,
        title: const Text(
          'Review Notes',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _fetchReviewers,
            tooltip: 'Refresh review notes',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: _primary,
            onRefresh: _loadScreen,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: _buildContent(),
                  ),
                ),
              ],
            ),
          ),
          if (_isDeleting)
            const ColoredBox(
              color: Color(0x44000000),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _classes.isEmpty || _isDeleting ? null : () => _openForm(),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Reviewer'),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const SizedBox(
        height: 420,
        child: Center(child: CircularProgressIndicator(color: _primary)),
      );
    }

    if (_errorMessage != null && _classes.isEmpty) {
      return _MessageCard(
        icon: Icons.error_outline_rounded,
        title: 'Unable to load review notes',
        message: _errorMessage!,
        onPressed: _loadScreen,
      );
    }

    if (_classes.isEmpty) {
      return const _MessageCard(
        icon: Icons.class_outlined,
        title: 'No assigned classes',
        message: 'Assign a class to this teacher before creating review notes.',
      );
    }

    final topics = _selectedSubject == null
        ? const <String>[]
        : reviewerTopics[_selectedSubject] ?? const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Create reviewers per class and topic. Students only see published notes.',
          style: TextStyle(color: _muted, height: 1.4),
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<int>(
          value: _selectedClassId,
          decoration: _inputDecoration('Class', Icons.class_outlined),
          items: _classes
              .map(
                (item) => DropdownMenuItem<int>(
                  value: _toInt(item['class_id']),
                  child: Text(
                    _classLabel(item),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (value) async {
            setState(() {
              _selectedClassId = value;
            });
            await _fetchReviewers();
          },
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final stack = constraints.maxWidth < 520;
            final subjectField = DropdownButtonFormField<String?>(
              value: _selectedSubject,
              decoration: _inputDecoration(
                'Subject',
                Icons.calculate_outlined,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All subjects'),
                ),
                ...reviewerTopics.keys.map(
                  (subject) => DropdownMenuItem<String?>(
                    value: subject,
                    child: Text(subject),
                  ),
                ),
              ],
              onChanged: (value) async {
                setState(() {
                  _selectedSubject = value;
                  _selectedTopic = null;
                });
                await _fetchReviewers();
              },
            );
            final topicField = DropdownButtonFormField<String?>(
              value: _selectedTopic,
              decoration: _inputDecoration(
                'Topic',
                Icons.topic_outlined,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All topics'),
                ),
                ...topics.map(
                  (topic) => DropdownMenuItem<String?>(
                    value: topic,
                    child: Text(topic, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: _selectedSubject == null
                  ? null
                  : (value) async {
                      setState(() {
                        _selectedTopic = value;
                      });
                      await _fetchReviewers();
                    },
            );

            if (stack) {
              return Column(
                children: [
                  subjectField,
                  const SizedBox(height: 12),
                  topicField,
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: subjectField),
                const SizedBox(width: 12),
                Expanded(child: topicField),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        if (_reviewers.isEmpty)
          const _MessageCard(
            icon: Icons.auto_stories_outlined,
            title: 'No review notes yet',
            message: 'Tap Add Reviewer to create the first topic reviewer.',
          )
        else
          ..._reviewers.map(_buildReviewerCard),
      ],
    );
  }

  Widget _buildReviewerCard(Map<String, dynamic> reviewer) {
    final published = reviewer['is_published'] == true ||
        reviewer['is_published'] == 1 ||
        reviewer['is_published'] == '1';
    final images = reviewer['images'] is List ? reviewer['images'] as List : [];

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: _surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openForm(reviewer),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 15, 8, 15),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.11),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: _orange,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reviewer['title']?.toString() ?? 'Untitled reviewer',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _text,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${reviewer['subject'] ?? ''} • ${reviewer['topic'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 5,
                        children: [
                          _StatusChip(
                            label: published ? 'Published' : 'Draft',
                            color: published
                                ? const Color(0xFF27865A)
                                : _muted,
                          ),
                          if (images.isNotEmpty)
                            _StatusChip(
                              label: '${images.length} image${images.length == 1 ? '' : 's'}',
                              color: _primary,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openForm(reviewer);
                    } else if (value == 'delete') {
                      _deleteReviewer(reviewer);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined),
                          SizedBox(width: 10),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, color: Colors.red),
                          SizedBox(width: 10),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _border),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 48),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(icon, color: _muted, size: 50),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _text,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, height: 1.4),
          ),
          if (onPressed != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }
}
