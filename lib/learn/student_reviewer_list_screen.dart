import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/aoi_config.dart';
import '../services/offline_practice_service.dart';
import '../utils/user_error_message.dart';
import 'student_reviewer_details_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Color(0xFFFFFFFF);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);

class StudentReviewerListScreen extends StatefulWidget {
  const StudentReviewerListScreen({
    super.key,
    required this.studentId,
    required this.token,
    required this.subject,
    required this.topic,
    required this.primaryColor,
  });

  final String token;
  final int studentId;
  final String subject;
  final String topic;
  final Color primaryColor;

  @override
  State<StudentReviewerListScreen> createState() =>
      _StudentReviewerListScreenState();
}

class _StudentReviewerListScreenState extends State<StudentReviewerListScreen> {
  String get baseUrl => ApiConfig.baseUrl;

  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _reviewers = [];
  final _offlinePractice = OfflinePracticeService.instance;

  @override
  void initState() {
    super.initState();
    _fetchReviewers();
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

  Future<void> _fetchReviewers() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse('$baseUrl/api/reviewers').replace(
        queryParameters: {
          'subject': widget.subject,
          'topic': widget.topic,
        },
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

      final reviewersWithOfflineImages =
          await _offlinePractice.downloadReviewerImages(reviewers);

      await _offlinePractice.cacheReviewers(
        studentId: widget.studentId,
        subject: widget.subject,
        topic: widget.topic,
        reviewers: reviewersWithOfflineImages,
      );

      if (!mounted) return;
      setState(() {
        _reviewers = reviewersWithOfflineImages;
      });
    } catch (error) {
      if (!mounted) return;

      final cached = _offlinePractice.cachedReviewers(
        studentId: widget.studentId,
        subject: widget.subject,
        topic: widget.topic,
      );

      setState(() {
        if (cached != null) {
          _reviewers = cached;
          _errorMessage = null;
        } else {
          _errorMessage = userFriendlyError(error);
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openReviewer(Map<String, dynamic> reviewer) async {
    final startPractice = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StudentReviewerDetailsScreen(
          reviewer: reviewer,
          primaryColor: widget.primaryColor,
        ),
      ),
    );

    if (startPractice == true && mounted) {
      Navigator.pop(context, true);
    }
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
            icon: Icon(Icons.refresh_rounded, color: widget.primaryColor),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: widget.primaryColor,
        onRefresh: _fetchReviewers,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _buildContent(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: widget.primaryColor,
        borderRadius: BorderRadius.circular(21),
        boxShadow: [
          BoxShadow(
            color: widget.primaryColor.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.auto_stories_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.topic,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.subject} • Review before practicing',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.86),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return SizedBox(
        height: 330,
        child: Center(
          child: CircularProgressIndicator(color: widget.primaryColor),
        ),
      );
    }

    if (_errorMessage != null) {
      return _StateCard(
        icon: Icons.error_outline_rounded,
        title: 'Unable to load review notes',
        message: _errorMessage!,
        action: FilledButton.icon(
          onPressed: _fetchReviewers,
          icon: const Icon(Icons.refresh),
          label: const Text('Try Again'),
        ),
      );
    }

    if (_reviewers.isEmpty) {
      return const _StateCard(
        icon: Icons.menu_book_outlined,
        title: 'No reviewer published yet',
        message: 'Your teacher has not published review notes for this topic.',
      );
    }

    return Column(
      children: _reviewers.map(_buildReviewerCard).toList(),
    );
  }

  Widget _buildReviewerCard(Map<String, dynamic> reviewer) {
    final images = reviewer['images'] is List ? reviewer['images'] as List : [];
    final teacherName = reviewer['teacher_name']?.toString();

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
          onTap: () => _openReviewer(reviewer),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: widget.primaryColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    color: widget.primaryColor,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reviewer['title']?.toString() ?? 'Topic Reviewer',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _text,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (teacherName != null && teacherName.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Prepared by $teacherName',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                      if (images.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.image_outlined,
                              color: widget.primaryColor,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${images.length} image${images.length == 1 ? '' : 's'}',
                              style: TextStyle(
                                color: widget.primaryColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, color: _muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 50),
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
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}
