import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../navigation.dart';
import '../teacher/navigation/teacher_navigation.dart';
import '../admin/admin_navigation.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String baseUrl =
      'https://sipnayan-backend-production.up.railway.app';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _studentNumberController =
      TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _studentNumberController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse(
          '$baseUrl/api/auth/login',
        ),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'student_number': _studentNumberController.text.trim(),
          'password': _passwordController.text,
        }),
      );

      dynamic decoded;

      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        if (!mounted) return;

        _showMessage(
          'Invalid response from server.',
        );

        return;
      }

      if (response.statusCode != 200) {
        String message = 'Login failed.';

        if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
        }

        if (!mounted) return;

        _showMessage(message);

        return;
      }

      if (decoded is! Map) {
        if (!mounted) return;

        _showMessage(
          'Invalid login response.',
        );

        return;
      }

      final Map<String, dynamic> responseData =
          Map<String, dynamic>.from(decoded);

      /*
       * Supports either response:
       *
       * {
       *   "token": "...",
       *   "user_id": 1,
       *   "role": "Student",
       *   "full_name": "...",
       *   "class_id": 1
       * }
       *
       * OR:
       *
       * {
       *   "token": "...",
       *   "user": {
       *      "user_id": 1,
       *      "role": "Student",
       *      "full_name": "...",
       *      "class_id": 1
       *   }
       * }
       */

      final String token = responseData['token']?.toString() ?? '';

      Map<String, dynamic> userData;

      if (responseData['user'] is Map) {
        userData = Map<String, dynamic>.from(
          responseData['user'],
        );
      } else {
        userData = responseData;
      }

      final String role = userData['role']?.toString() ?? '';

      final String fullName = userData['full_name']?.toString() ?? '';

      final int? userId = _toInt(
        userData['user_id'] ?? userData['id'],
      );

      final int? classId = _toInt(
        userData['class_id'],
      );

      if (token.isEmpty) {
        if (!mounted) return;

        _showMessage(
          'No authentication token was returned.',
        );

        return;
      }

      if (!mounted) {
        return;
      }

      // ============================
      // STUDENT LOGIN
      // ============================
      if (role == 'Student') {
        if (userId == null) {
          _showMessage(
            'Student ID was not returned.',
          );

          return;
        }

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => NavigationPage(
              studentId: userId,
              token: token,
            ),
          ),
          (route) => false,
        );

        return;
      }

      // ============================
      // TEACHER LOGIN
      // ============================
      if (role == 'Teacher') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => TeacherNavigation(
              token: token,
              teacherName: fullName,
              classId: classId,
            ),
          ),
          (route) => false,
        );

        return;
      }

      // ============================
      // ADMIN LOGIN
      // ============================
      if (role == 'Admin') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => AdminNavigation(
              token: token,
            ),
          ),
          (route) => false,
        );

        return;
      }

      _showMessage(
        'Unsupported account role: $role',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Unable to connect to the server.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  int? _toInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    return int.tryParse(
      value.toString(),
    );
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFAF5),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 440,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.calculate_outlined,
                      size: 72,
                      color: Color(0xFF245E68),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    const Text(
                      'Sipnayan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF171717),
                      ),
                    ),
                    const SizedBox(
                      height: 8,
                    ),
                    const Text(
                      'Sign in to continue',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: Color(0xFF6F6B68),
                      ),
                    ),
                    const SizedBox(
                      height: 36,
                    ),
                    Container(
                      padding: const EdgeInsets.all(
                        24,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                          20,
                        ),
                        border: Border.all(
                          color: const Color(
                            0xFFE6E0D5,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _studentNumberController,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Student / Employee Number',
                              hintText: 'Enter your account number',
                              prefixIcon: const Icon(
                                Icons.badge_outlined,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  12,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  12,
                                ),
                                borderSide: const BorderSide(
                                  color: Color(
                                    0xFFE6E0D5,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  12,
                                ),
                                borderSide: const BorderSide(
                                  color: Color(
                                    0xFF245E68,
                                  ),
                                  width: 2,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your account number.';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(
                            height: 18,
                          ),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!_isLoading) {
                                _login();
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  12,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  12,
                                ),
                                borderSide: const BorderSide(
                                  color: Color(
                                    0xFFE6E0D5,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  12,
                                ),
                                borderSide: const BorderSide(
                                  color: Color(
                                    0xFF245E68,
                                  ),
                                  width: 2,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password.';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(
                            height: 24,
                          ),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(
                                  0xFF245E68,
                                ),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: const Color(
                                  0xFF245E68,
                                ).withOpacity(
                                  0.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    12,
                                  ),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Sign In',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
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
