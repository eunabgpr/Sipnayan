import 'package:flutter/material.dart';

import 'assignment_api.dart';
import 'teacher_assignment_details_screen.dart';
import 'teacher_assignment_form_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _primary = Color(0xFF245E68);
const Color _border = Color(0xFFE6E0D5);
const Color _muted = Color(0xFF6F6B68);

class TeacherAssignmentListScreen extends StatefulWidget {
  const TeacherAssignmentListScreen({
    super.key,
    required this.token,
    this.classId,
  });

  final String token;
  final int? classId;

  @override
  State<TeacherAssignmentListScreen> createState() =>
      _TeacherAssignmentListScreenState();
}

class _TeacherAssignmentListScreenState
    extends State<TeacherAssignmentListScreen> {
  late final AssignmentApi _api;
  bool _loading = true;
  String? _error;
  String _filter = 'All';
  List<Map<String, dynamic>> _assignments = [];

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
      final data = await _api.getTeacherAssignments(classId: widget.classId);
      final items = (data['assignments'] as List<dynamic>? ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _assignments = items;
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

  List<Map<String, dynamic>> get _visibleAssignments {
    if (_filter == 'All') return _assignments;
    return _assignments
        .where((item) => item['status']?.toString() == _filter)
        .toList();
  }

  Future<void> _openForm({int? assignmentId}) async {
    if (widget.classId == null && assignmentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No assigned class was found.')),
      );
      return;
    }
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherAssignmentFormScreen(
          token: widget.token,
          classId: widget.classId,
          assignmentId: assignmentId,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _openDetails(Map<String, dynamic> assignment) async {
    final id = int.tryParse('${assignment['assignment_id']}');

    if (id == null) return;

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherAssignmentDetailsScreen(
          token: widget.token,
          assignmentId: id,
          classId: widget.classId,
        ),
      ),
    );

    if (changed == true) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: _background,
        title: const Text('Assignments'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Assignment'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
          children: [
            const Text(
              'Teacher-created activities are separate from generated practice.',
              style: TextStyle(color: _muted, height: 1.4),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _filter,
              decoration: _inputDecoration('Status'),
              items: const ['All', 'Draft', 'Published', 'Closed']
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _filter = value ?? 'All'),
            ),
            const SizedBox(height: 18),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _MessageCard(
                icon: Icons.error_outline_rounded,
                title: 'Unable to load assignments',
                message: _error!,
                buttonLabel: 'Try Again',
                onPressed: _load,
              )
            else if (_visibleAssignments.isEmpty)
              _MessageCard(
                icon: Icons.assignment_outlined,
                title: 'No assignments yet',
                message:
                    'Create a draft or publish an activity for your class.',
                buttonLabel: 'Create Assignment',
                onPressed: () => _openForm(),
              )
            else
              ..._visibleAssignments.map(
                (assignment) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AssignmentCard(
                    assignment: assignment,
                    onTap: () => _openDetails(assignment),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration(String label) => InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _border),
      ),
    );

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.assignment, required this.onTap});

  final Map<String, dynamic> assignment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = assignment['status']?.toString() ?? 'Draft';
    final statusColor = switch (status) {
      'Published' => const Color(0xFF23855B),
      'Closed' => const Color(0xFF6F6B68),
      _ => const Color(0xFFF57C32),
    };
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      assignment['title']?.toString() ?? 'Untitled Assignment',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(.11),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                '${assignment['subject']}  •  ${assignment['topic']}',
                style: const TextStyle(color: _muted),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  _Count(
                    icon: Icons.help_outline_rounded,
                    text: '${assignment['question_count'] ?? 0} questions',
                  ),
                  const SizedBox(width: 16),
                  _Count(
                    icon: Icons.check_circle_outline_rounded,
                    text: '${assignment['submission_count'] ?? 0} submissions',
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_right_rounded, color: _muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 17, color: _primary),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });
  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 40),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 48, color: _muted),
            const SizedBox(height: 14),
            Text(title,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted)),
            const SizedBox(height: 18),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      );
}
