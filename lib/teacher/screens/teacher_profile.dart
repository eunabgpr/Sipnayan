import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/aoi_config.dart';
import '../../screens/login.dart';

const Color teacherProfileBackground = Color(0xFFFBFAF5);
const Color teacherProfileSurface = Color(0xFFFFFFFF);
const Color teacherProfileBorder = Color(0xFFE6E0D5);

const Color teacherProfilePrimary = Color(0xFF245E68);
const Color teacherProfileSecondary = Color(0xFFF2A11F);
const Color teacherProfileRed = Color(0xFFB42335);

const Color teacherProfileText = Color(0xFF171717);
const Color teacherProfileMuted = Color(0xFF6F6B68);
const Color teacherProfileSoft = Color(0xFFF3EFE7);

class TeacherProfile extends StatefulWidget {
  final String teacherName;
  final String token;
  final int? classId;

  const TeacherProfile({
    super.key,
    required this.teacherName,
    required this.token,
    this.classId,
  });

  @override
  State<TeacherProfile> createState() => _TeacherProfileState();
}

class _TeacherProfileState extends State<TeacherProfile> {
  bool _isLoadingClasses = true;
  List<Map<String, dynamic>> _assignedClasses = [];

  String get _initial {
    final name = widget.teacherName.trim();

    if (name.isEmpty) {
      return 'T';
    }

    return name[0].toUpperCase();
  }

  String get _className {
    if (widget.classId == null) {
      return 'No assigned class';
    }

    return 'Assigned Class: ${widget.classId}';
  }

  @override
  void initState() {
    super.initState();
    _loadAssignedClasses();
  }

  Future<void> _loadAssignedClasses() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/teacher/classes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode != 200) return;

      final decoded = jsonDecode(response.body);
      final rawClasses = decoded is Map ? decoded['classes'] : null;

      if (!mounted || rawClasses is! List) return;

      setState(() {
        _assignedClasses = rawClasses
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      });
    } catch (_) {
      // The profile keeps the login-provided class fallback.
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingClasses = false;
        });
      }
    }
  }

  String _classLabel(Map<String, dynamic> item) {
    final grade = item['grade_level']?.toString() ?? 'Class';
    final section = item['section']?.toString() ?? '';
    final schoolYear = item['school_year']?.toString() ?? '';
    return '$grade${section.isEmpty ? '' : ' - $section'}'
        '${schoolYear.isEmpty ? '' : ' ($schoolYear)'}';
  }

  Future<void> _signOut(BuildContext context) async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text(
            'Are you sure you want to sign out?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Sign Out',
                style: TextStyle(
                  color: teacherProfileRed,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldSignOut != true || !context.mounted) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: teacherProfileBackground,
      appBar: AppBar(
        backgroundColor: teacherProfileBackground,
        surfaceTintColor: teacherProfileBackground,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(
            color: teacherProfileText,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            18,
            10,
            18,
            28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 520,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileCard(),
                  const SizedBox(height: 20),
                  const Text(
                    'Account Information',
                    style: TextStyle(
                      color: teacherProfileText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAccountInfo(),
                  const SizedBox(height: 20),
                  const Text(
                    'Assigned Classes',
                    style: TextStyle(
                      color: teacherProfileText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAssignedClasses(),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _signOut(context);
                      },
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: teacherProfileRed,
                      ),
                      label: const Text(
                        'Sign Out',
                        style: TextStyle(
                          color: teacherProfileRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: teacherProfileRed,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: teacherProfilePrimary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: teacherProfileSecondary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              _initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.teacherName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _className,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.82),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.school_rounded,
                  size: 17,
                  color: Colors.white,
                ),
                SizedBox(width: 7),
                Text(
                  'Teacher',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountInfo() {
    return Container(
      decoration: BoxDecoration(
        color: teacherProfileSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: teacherProfileBorder,
        ),
      ),
      child: Column(
        children: [
          _ProfileInfoRow(
            icon: Icons.person_outline_rounded,
            label: 'Full Name',
            value: widget.teacherName,
          ),
          const Divider(height: 1),
          const _ProfileInfoRow(
            icon: Icons.badge_outlined,
            label: 'Role',
            value: 'Teacher',
          ),
          const Divider(height: 1),
          _ProfileInfoRow(
            icon: Icons.class_outlined,
            label: 'Assigned Class',
            value: widget.classId?.toString() ?? 'None',
          ),
          const Divider(height: 1),
          const _ProfileInfoRow(
            icon: Icons.check_circle_outline_rounded,
            label: 'Status',
            value: 'Active',
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedClasses() {
    if (_isLoadingClasses) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_assignedClasses.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: teacherProfileSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: teacherProfileBorder),
        ),
        child: const Text(
          'No classes assigned.',
          style: TextStyle(color: teacherProfileMuted),
        ),
      );
    }

    return Column(
      children: _assignedClasses.map((item) {
        final studentCount = item['total_students']?.toString() ?? '0';

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: teacherProfileSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: teacherProfileBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: teacherProfileSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.class_outlined,
                  color: teacherProfilePrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _classLabel(item),
                      style: const TextStyle(
                        color: teacherProfileText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$studentCount students',
                      style: const TextStyle(color: teacherProfileMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 14,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: teacherProfileSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: teacherProfilePrimary,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: teacherProfileMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: teacherProfileText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
