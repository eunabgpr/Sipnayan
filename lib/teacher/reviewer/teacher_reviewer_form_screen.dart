import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import 'teacher_reviewer_list_screen.dart';

const Color _background = Color(0xFFFBFAF5);
const Color _surface = Color(0xFFFFFFFF);
const Color _primary = Color(0xFF245E68);
const Color _orange = Color(0xFFF57C32);
const Color _text = Color(0xFF171717);
const Color _muted = Color(0xFF6F6B68);
const Color _border = Color(0xFFE6E0D5);

class TeacherReviewerFormScreen extends StatefulWidget {
  const TeacherReviewerFormScreen({
    super.key,
    required this.token,
    required this.classes,
    this.initialClassId,
    this.reviewer,
  });

  final String token;
  final List<Map<String, dynamic>> classes;
  final int? initialClassId;
  final Map<String, dynamic>? reviewer;

  @override
  State<TeacherReviewerFormScreen> createState() =>
      _TeacherReviewerFormScreenState();
}

class _TeacherReviewerFormScreenState
    extends State<TeacherReviewerFormScreen> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _picker = ImagePicker();

  int? _classId;
  String _subject = reviewerTopics.keys.first;
  late String _topic;
  bool _isPublished = false;
  bool _isSaving = false;
  List<XFile> _newImages = [];
  List<Map<String, dynamic>> _existingImages = [];

  bool get _isEditing => widget.reviewer != null;

  @override
  void initState() {
    super.initState();

    _topic = reviewerTopics[_subject]!.first;
    final reviewer = widget.reviewer;

    if (reviewer != null) {
      _classId = _toInt(reviewer['class_id']);
      _subject = reviewer['subject']?.toString() ?? _subject;
      final topics = reviewerTopics[_subject] ?? const <String>[];
      final savedTopic = reviewer['topic']?.toString();
      _topic = topics.contains(savedTopic)
          ? savedTopic!
          : (topics.isNotEmpty ? topics.first : '');
      _titleController.text = reviewer['title']?.toString() ?? '';
      _contentController.text = reviewer['content']?.toString() ?? '';
      _isPublished = _toBool(reviewer['is_published']);

      final images = reviewer['images'];
      if (images is List) {
        _existingImages = images
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } else {
      final initialExists = widget.classes.any(
        (item) => _toInt(item['class_id']) == widget.initialClassId,
      );
      _classId = initialExists
          ? widget.initialClassId
          : widget.classes.isEmpty
              ? null
              : _toInt(widget.classes.first['class_id']);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  bool _toBool(dynamic value) {
    return value == true || value == 1 || value == '1';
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

  String _classLabel(Map<String, dynamic> item) {
    return '${item['grade_level'] ?? ''} • ${item['section'] ?? ''} '
        '(${item['school_year'] ?? ''})';
  }

  Future<void> _pickImages() async {
    final remaining = 5 - _newImages.length;

    if (remaining <= 0) {
      _showMessage('A single upload accepts up to 5 images.', isError: true);
      return;
    }

    try {
      final selected = await _picker.pickMultiImage(
        imageQuality: 88,
      );

      if (selected.isEmpty || !mounted) return;

      setState(() {
        _newImages = [
          ..._newImages,
          ...selected.take(remaining),
        ];
      });

      if (selected.length > remaining) {
        _showMessage('Only the first $remaining selected images were added.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to select images.', isError: true);
      }
    }
  }

  String _mimeTypeFor(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Future<void> _uploadImages(int reviewerId) async {
    if (_newImages.isEmpty) return;

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/reviewers/$reviewerId/images'),
    );
    request.headers['Authorization'] = 'Bearer ${widget.token}';

    for (final image in _newImages) {
      final bytes = await image.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'images',
          bytes,
          filename: image.name,
          contentType: MediaType.parse(_mimeTypeFor(image.name)),
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final data = _decode(response);

    if (response.statusCode != 201) {
      throw Exception(
        data['message']?.toString() ?? 'Reviewer saved, but images failed.',
      );
    }
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final classId = _classId;
    if (classId == null) {
      _showMessage('Select a class.', isError: true);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final payload = jsonEncode({
        'class_id': classId,
        'subject': _subject,
        'topic': _topic,
        'title': _titleController.text.trim(),
        'content': _contentController.text.trim(),
        'is_published': _isPublished,
      });

      late http.Response response;

      if (_isEditing) {
        final reviewerId = _toInt(widget.reviewer!['reviewer_id']);
        if (reviewerId == null) {
          throw Exception('Reviewer ID is missing.');
        }

        response = await http.put(
          Uri.parse('$baseUrl/api/reviewers/$reviewerId'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${widget.token}',
          },
          body: payload,
        );

        final data = _decode(response);
        if (response.statusCode != 200) {
          throw Exception(
            data['message']?.toString() ?? 'Failed to update review notes.',
          );
        }

        await _uploadImages(reviewerId);
      } else {
        response = await http.post(
          Uri.parse('$baseUrl/api/reviewers'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${widget.token}',
          },
          body: payload,
        );

        final data = _decode(response);
        if (response.statusCode != 201) {
          throw Exception(
            data['message']?.toString() ?? 'Failed to create review notes.',
          );
        }

        final reviewerId = _toInt(data['reviewer_id']);
        if (reviewerId == null) {
          throw Exception('The server did not return the reviewer ID.');
        }

        await _uploadImages(reviewerId);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        _showMessage(
          error.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _deleteExistingImage(Map<String, dynamic> image) async {
    final reviewerId = _toInt(widget.reviewer?['reviewer_id']);
    final imageId = _toInt(image['image_id']);

    if (reviewerId == null || imageId == null) return;

    try {
      final response = await http.delete(
        Uri.parse(
          '$baseUrl/api/reviewers/$reviewerId/images/$imageId',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );
      final data = _decode(response);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _existingImages.removeWhere(
            (item) => _toInt(item['image_id']) == imageId,
          );
        });
      } else {
        _showMessage(
          data['message']?.toString() ?? 'Failed to delete image.',
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not connect to the server.', isError: true);
      }
    }
  }

  String _fullImageUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$baseUrl${path.startsWith('/') ? path : '/$path'}';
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
    final topics = reviewerTopics[_subject] ?? const <String>[];

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _text,
        title: Text(
          _isEditing ? 'Edit Review Notes' : 'Add Review Notes',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildDetailsCard(topics),
                    const SizedBox(height: 16),
                    _buildImagesCard(),
                    const SizedBox(height: 16),
                    _buildPublishCard(),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 55,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: _primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _isSaving
                              ? 'Saving...'
                              : _isPublished
                                  ? 'Save and Publish'
                                  : 'Save as Draft',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsCard(List<String> topics) {
    return _FormCard(
      title: 'Reviewer Details',
      icon: Icons.edit_note_rounded,
      child: Column(
        children: [
          DropdownButtonFormField<int>(
            value: _classId,
            decoration: _inputDecoration('Class', Icons.class_outlined),
            items: widget.classes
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
            onChanged: (value) {
              setState(() {
                _classId = value;
              });
            },
            validator: (value) => value == null ? 'Select a class.' : null,
          ),
          const SizedBox(height: 13),
          LayoutBuilder(
            builder: (context, constraints) {
              final subjectField = DropdownButtonFormField<String>(
                value: _subject,
                decoration: _inputDecoration(
                  'Subject',
                  Icons.calculate_outlined,
                ),
                items: reviewerTopics.keys
                    .map(
                      (subject) => DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _subject = value;
                    _topic = reviewerTopics[value]!.first;
                  });
                },
              );
              final topicField = DropdownButtonFormField<String>(
                value: topics.contains(_topic) ? _topic : topics.first,
                decoration: _inputDecoration('Topic', Icons.topic_outlined),
                items: topics
                    .map(
                      (topic) => DropdownMenuItem(
                        value: topic,
                        child: Text(topic, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _topic = value;
                  });
                },
              );

              if (constraints.maxWidth < 520) {
                return Column(
                  children: [
                    subjectField,
                    const SizedBox(height: 13),
                    topicField,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: subjectField),
                  const SizedBox(width: 13),
                  Expanded(child: topicField),
                ],
              );
            },
          ),
          const SizedBox(height: 13),
          TextFormField(
            controller: _titleController,
            maxLength: 150,
            decoration: _inputDecoration(
              'Reviewer title',
              Icons.title_rounded,
            ).copyWith(
              hintText: 'Example: Basic Operations Reviewer',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a reviewer title.'
                : null,
          ),
          const SizedBox(height: 4),
          TextFormField(
            controller: _contentController,
            minLines: 10,
            maxLines: 20,
            keyboardType: TextInputType.multiline,
            decoration: _inputDecoration(
              'Review notes',
              Icons.notes_rounded,
            ).copyWith(
              alignLabelWithHint: true,
              hintText:
                  'Add explanations, formulas, examples, and reminders...',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter the review notes.'
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildImagesCard() {
    return _FormCard(
      title: 'Reviewer Images',
      icon: Icons.image_outlined,
      trailing: TextButton.icon(
        onPressed: _isSaving ? null : _pickImages,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Add Images'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Add diagrams, formulas, worked examples, or lesson illustrations.',
            style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
          ),
          if (_existingImages.isEmpty && _newImages.isEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 30),
              decoration: BoxDecoration(
                color: _background,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: _border),
              ),
              child: const Column(
                children: [
                  Icon(Icons.photo_library_outlined, color: _muted, size: 38),
                  SizedBox(height: 9),
                  Text('No images added', style: TextStyle(color: _muted)),
                ],
              ),
            ),
          ],
          if (_existingImages.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Uploaded images',
              style: TextStyle(color: _text, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _existingImages.map(_buildExistingImage).toList(),
            ),
          ],
          if (_newImages.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'New images',
              style: TextStyle(color: _text, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(
                _newImages.length,
                _buildPendingImage,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExistingImage(Map<String, dynamic> image) {
    return _ImageTile(
      child: Image.network(
        _fullImageUrl(image['image_url']?.toString() ?? ''),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(Icons.broken_image_outlined, color: _muted),
        ),
      ),
      onDelete: _isSaving ? null : () => _deleteExistingImage(image),
    );
  }

  Widget _buildPendingImage(int index) {
    final image = _newImages[index];

    return _ImageTile(
      child: FutureBuilder<Uint8List>(
        future: image.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return Image.memory(snapshot.data!, fit: BoxFit.cover);
          }
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        },
      ),
      onDelete: _isSaving
          ? null
          : () {
              setState(() {
                _newImages.removeAt(index);
              });
            },
    );
  }

  Widget _buildPublishCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _isPublished
            ? const Color(0xFF27865A).withOpacity(0.08)
            : _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _isPublished ? const Color(0xFF27865A) : _border,
        ),
      ),
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        value: _isPublished,
        activeColor: const Color(0xFF27865A),
        title: const Text(
          'Publish to students',
          style: TextStyle(color: _text, fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          _isPublished
              ? 'Students in the selected class will see these notes.'
              : 'The reviewer stays private as a teacher draft.',
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        onChanged: _isSaving
            ? null
            : (value) {
                setState(() {
                  _isPublished = value;
                });
              },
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

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: _orange),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 17),
          child,
        ],
      ),
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({required this.child, this.onDelete});

  final Widget child;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      height: 100,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: ColoredBox(color: _background, child: child),
          ),
          Positioned(
            right: 5,
            top: 5,
            child: Material(
              color: Colors.black.withOpacity(0.65),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onDelete,
                child: const Padding(
                  padding: EdgeInsets.all(5),
                  child: Icon(Icons.close, color: Colors.white, size: 17),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
