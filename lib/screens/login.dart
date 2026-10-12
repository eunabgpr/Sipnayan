import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../navigation.dart';
import '../utils/user_error_message.dart';
import '../teacher/navigation/teacher_navigation.dart';
import '../admin/admin_navigation.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _studentNumberController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      final response = await http
          .post(
            Uri.parse(
              'https://sipnayan-backend-production.up.railway.app/api/auth/login',
            ),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'student_number': _studentNumberController.text.trim(),
              'password': _passwordController.text.trim(),
            }),
          )
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => throw Exception(
              'The server is busy. Please try again in a moment.',
            ),
          );

      final dynamic decodedBody = jsonDecode(response.body);

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception(
          'Invalid response from the server.',
        );
      }

      final Map<String, dynamic> data = decodedBody;

      if (!mounted) {
        return;
      }

      if (response.statusCode == 200) {
        final dynamic userData = data['user'];

        if (userData is! Map) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Invalid user data received.',
              ),
            ),
          );

          return;
        }

        final Map<String, dynamic> user = Map<String, dynamic>.from(
          userData,
        );

        final String role = user['role']?.toString().trim() ?? '';

        final String token = data['token']?.toString().trim() ?? '';

        final int? userId = int.tryParse(
          user['user_id']?.toString() ?? '',
        );

        final int? classId = int.tryParse(
          user['class_id']?.toString() ?? '',
        );

        final List<Map<String, dynamic>> classes =
            (user['classes'] as List<dynamic>? ?? const [])
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList();

        final String fullName = user['full_name']?.toString() ?? 'User';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Welcome $fullName!',
            ),
          ),
        );

        // =========================
        // ADMIN
        // =========================
        if (role.toLowerCase() == 'admin') {
          if (token.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Invalid admin login response.',
                ),
              ),
            );

            return;
          }

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => AdminNavigation(
                token: token,
              ),
            ),
          );

          return;
        }

        // =========================
        // TEACHER
        // =========================
        if (role.toLowerCase() == 'teacher') {
          if (token.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Invalid teacher login response.',
                ),
              ),
            );

            return;
          }

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => TeacherNavigation(
                teacherName: fullName,
                classId: classId,
                initialClasses: classes,
                token: token,
              ),
            ),
          );

          return;
        }

        // =========================
        // STUDENT
        // =========================
        if (role.toLowerCase() == 'student') {
          if (userId == null || token.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Invalid student login response.',
                ),
              ),
            );

            return;
          }

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => NavigationPage(
                studentId: userId,
                token: token,
              ),
            ),
          );

          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unsupported account role: $role',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message']?.toString() ?? 'Login failed.',
            ),
          ),
        );
      }
    } on FormatException {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The server returned an invalid response.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyError(e, fallback: 'Unable to sign in.'),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _studentNumberController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  InputDecoration _loginInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    required Color fieldColor,
    required Color borderColor,
    required Color primaryColor,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(prefixIcon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: fieldColor,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          18,
        ),
        borderSide: BorderSide(
          color: borderColor,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          18,
        ),
        borderSide: BorderSide(
          color: primaryColor,
          width: 1.8,
        ),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    const Color backgroundColor = Color(0xFFFBFAF5);

    const Color cardColor = Color(0xFFFFFFFF);

    const Color primaryColor = Color(0xFF98B7BD);

    const Color darkTextColor = Color(0xFF171717);

    const Color secondaryTextColor = Color(0xFF737373);

    const Color borderColor = Color(0xFFE4E1D8);

    const Color fieldColor = Color(0xFFFEFDF9);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 28,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 56,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 430,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFF1F4F1,
                            ),
                            borderRadius: BorderRadius.circular(
                              26,
                            ),
                            border: Border.all(
                              color: const Color(
                                0xFFD7E1DF,
                              ),
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 62,
                            height: 62,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(
                          height: 22,
                        ),
                        const Text(
                          'X.L.N.S.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: darkTextColor,
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(
                          height: 8,
                        ),
                        const Text(
                          'Welcome back! Continue your mathematics journey.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(
                          height: 34,
                        ),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(
                            24,
                            28,
                            24,
                            24,
                          ),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(
                              28,
                            ),
                            border: Border.all(
                              color: borderColor,
                              width: 1.2,
                            ),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'User Number',
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                                TextFormField(
                                  controller: _studentNumberController,
                                  textInputAction: TextInputAction.next,
                                  style: const TextStyle(
                                    color: darkTextColor,
                                    fontSize: 16,
                                  ),
                                  decoration: _loginInputDecoration(
                                    hintText:
                                        'Enter your student number or teacher number',
                                    prefixIcon: Icons.person_outline_rounded,
                                    fieldColor: fieldColor,
                                    borderColor: borderColor,
                                    primaryColor: primaryColor,
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Enter your student number or teacher number';
                                    }

                                    return null;
                                  },
                                ),
                                const SizedBox(
                                  height: 20,
                                ),
                                const Text(
                                  'Password',
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  style: const TextStyle(
                                    color: darkTextColor,
                                    fontSize: 16,
                                  ),
                                  onFieldSubmitted: (_) {
                                    if (!_loading) {
                                      _login();
                                    }
                                  },
                                  decoration: _loginInputDecoration(
                                    hintText: 'Enter password',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    fieldColor: fieldColor,
                                    borderColor: borderColor,
                                    primaryColor: primaryColor,
                                    suffixIcon: IconButton(
                                      onPressed: () {
                                        setState(
                                          () {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          },
                                        );
                                      },
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Enter password';
                                    }

                                    return null;
                                  },
                                ),
                                const SizedBox(
                                  height: 26,
                                ),
                                SizedBox(
                                  height: 58,
                                  child: ElevatedButton(
                                    onPressed: _loading ? null : _login,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor:
                                          primaryColor.withOpacity(
                                        0.6,
                                      ),
                                      disabledForegroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          18,
                                        ),
                                      ),
                                    ),
                                    child: _loading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : const Text(
                                            'Sign In',
                                            style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(
                                  height: 24,
                                ),
                                const Row(
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: borderColor,
                                        thickness: 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      child: Text(
                                        'or',
                                        style: TextStyle(
                                          color: secondaryTextColor,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: borderColor,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: 24,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: fieldColor,
                                    borderRadius: BorderRadius.circular(
                                      18,
                                    ),
                                    border: Border.all(
                                      color: borderColor,
                                    ),
                                  ),
                                  child: const Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.help_outline_rounded,
                                        color: secondaryTextColor,
                                        size: 22,
                                      ),
                                      SizedBox(
                                        width: 12,
                                      ),
                                      Expanded(
                                        child: Text(
                                          'Need help accessing your account?\nPlease contact your teacher or administrator.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: secondaryTextColor,
                                            fontSize: 13,
                                            height: 1.5,
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 22,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(
                                  height: 22,
                                ),
                                const Text(
                                  'X.L.N.S. v1.0',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
