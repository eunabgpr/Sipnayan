import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminDashboard extends StatefulWidget {
  final String token;

  const AdminDashboard({
    super.key,
    required this.token,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  bool _isLoading = true;
  String? _errorMessage;

  int totalStudents = 0;
  int totalTeachers = 0;
  int totalClasses = 0;
  int activeUsers = 0;
  int inactiveUsers = 0;

  @override
  void initState() {
    super.initState();
    _fetchDashboard();
  }

  Future<void> _fetchDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/dashboard'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          totalStudents = data['totalStudents'] ?? 0;
          totalTeachers = data['totalTeachers'] ?? 0;
          totalClasses = data['totalClasses'] ?? 0;
          activeUsers = data['activeUsers'] ?? 0;
          inactiveUsers = data['inactiveUsers'] ?? 0;
        });
      } else {
        final data = jsonDecode(response.body);

        setState(() {
          _errorMessage = data['message'] ?? 'Failed to load dashboard.';
        });
      }
    } catch (error) {
      setState(() {
        _errorMessage = 'Unable to connect to the server.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFAF5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFBFAF5),
        elevation: 0,
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(
            color: Color(0xFF171717),
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _fetchDashboard,
            icon: const Icon(
              Icons.refresh,
              color: Color(0xFF245E68),
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF245E68),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 52,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFF6F6B68),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _fetchDashboard,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF245E68),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchDashboard,
      color: const Color(0xFF245E68),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          20,
          24,
          20,
          32,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 1000,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overview',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF171717),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Manage Sipnayan users and classes.',
                  style: TextStyle(
                    fontSize: 15,
                    color: Color(0xFF6F6B68),
                  ),
                ),
                const SizedBox(height: 28),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 700;

                    if (isWide) {
                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          _statCard(
                            title: 'Students',
                            value: totalStudents,
                            icon: Icons.school_outlined,
                            width: (constraints.maxWidth - 32) / 3,
                          ),
                          _statCard(
                            title: 'Teachers',
                            value: totalTeachers,
                            icon: Icons.person_outline,
                            width: (constraints.maxWidth - 32) / 3,
                          ),
                          _statCard(
                            title: 'Classes',
                            value: totalClasses,
                            icon: Icons.class_outlined,
                            width: (constraints.maxWidth - 32) / 3,
                          ),
                          _statCard(
                            title: 'Active Users',
                            value: activeUsers,
                            icon: Icons.check_circle_outline,
                            width: (constraints.maxWidth - 16) / 2,
                          ),
                          _statCard(
                            title: 'Inactive Users',
                            value: inactiveUsers,
                            icon: Icons.pause_circle_outline,
                            width: (constraints.maxWidth - 16) / 2,
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _statCard(
                          title: 'Students',
                          value: totalStudents,
                          icon: Icons.school_outlined,
                        ),
                        const SizedBox(height: 14),
                        _statCard(
                          title: 'Teachers',
                          value: totalTeachers,
                          icon: Icons.person_outline,
                        ),
                        const SizedBox(height: 14),
                        _statCard(
                          title: 'Classes',
                          value: totalClasses,
                          icon: Icons.class_outlined,
                        ),
                        const SizedBox(height: 14),
                        _statCard(
                          title: 'Active Users',
                          value: activeUsers,
                          icon: Icons.check_circle_outline,
                        ),
                        const SizedBox(height: 14),
                        _statCard(
                          title: 'Inactive Users',
                          value: inactiveUsers,
                          icon: Icons.pause_circle_outline,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required String title,
    required int value,
    required IconData icon,
    double? width,
  }) {
    return SizedBox(
      width: width ?? double.infinity,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFE6E0D5),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFF245E68).withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF245E68),
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6F6B68),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
