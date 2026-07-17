import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'learn.dart';
import 'quizzes.dart';
import 'progress.dart';
import 'profile.dart';
import 'theme_controller.dart';
import 'navigation.dart';
import 'models/user.dart';
import 'screens/login.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  Hive.registerAdapter(UserAdapter());

  final box = await Hive.openBox<User>('users');

  // ==========================
  // TEMPORARY - FOR DEBUGGING
  // Remove these two lines after login works.
  // ==========================
  await box.clear();

  final users = [
    User(
      id: 1,
      email: 'student1@example.com',
      password: 'password123',
      name: 'Student One',
      xp: 10,
    ),
    User(
      id: 2,
      email: 'student2@example.com',
      password: 'password123',
      name: 'Student Two',
      xp: 20,
    ),
    User(
      id: 3,
      email: 'student3@example.com',
      password: 'password123',
      name: 'Student Three',
      xp: 30,
    ),
    User(
      id: 4,
      email: 'student4@example.com',
      password: 'password123',
      name: 'Student Four',
      xp: 40,
    ),
    User(
      id: 5,
      email: 'student5@example.com',
      password: 'password123',
      name: 'Student Five',
      xp: 50,
    ),
  ];

  for (final user in users) {
    await box.put(user.email, user);
  }

  // Print users in the console
  print("========== USERS ==========");
  for (final key in box.keys) {
    final user = box.get(key);
    print("$key -> ${user?.name}");
  }

  runApp(const SipnayanApp());

  print("Box opened");
  print("Number of users: ${box.length}");
}

class SipnayanApp extends StatefulWidget {
  const SipnayanApp({super.key});

  static _SipnayanAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_SipnayanAppState>();

  @override
  _SipnayanAppState createState() => _SipnayanAppState();
}

class _SipnayanAppState extends State<SipnayanApp> {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7C3AED),
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFF7C3AED),
      secondary: const Color(0xFFFF8A00),
      tertiary: const Color(0xFF22C55E),
      surface: const Color(0xFFFFF9FF),
      onSurface: const Color(0xFF1E1B4B),
    );

    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFA78BFA),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFFA78BFA),
      secondary: const Color(0xFFFFA726),
      tertiary: const Color(0xFF34D399),
      surface: const Color(0xFF121027),
      onSurface: const Color(0xFFF5F3FF),
    );

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SIPNAYAN',
          themeMode: mode,
          theme: _buildTheme(lightScheme, Brightness.light),
          darkTheme: _buildTheme(darkScheme, Brightness.dark),
          home: const LoginScreen(),
          routes: {
            '/learn': (context) => const LearnScreen(),
            '/quizzes': (context) => const QuizzesScreen(),
            '/progress': (context) => const ProgressScreen(),
            '/profile': (context) => const ProfileScreen(),
          },
        );
      },
    );
  }

  ThemeData _buildTheme(ColorScheme scheme, Brightness brightness) {
    final baseText = brightness == Brightness.dark
        ? Typography.whiteMountainView
        : Typography.blackMountainView;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: brightness == Brightness.dark
          ? const Color(0xFF0C0A1A)
          : const Color(0xFFF7F2FF),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      textTheme: baseText.copyWith(
        headlineLarge: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.0,
          height: 1.0,
          color: brightness == Brightness.dark
              ? const Color(0xFFF5F3FF)
              : const Color(0xFF120F2E),
        ),
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: brightness == Brightness.dark
              ? const Color(0xFFF5F3FF)
              : const Color(0xFF120F2E),
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: brightness == Brightness.dark
              ? const Color(0xFFF5F3FF)
              : const Color(0xFF120F2E),
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: brightness == Brightness.dark
              ? const Color(0xFFF5F3FF)
              : const Color(0xFF120F2E),
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.45,
          color: brightness == Brightness.dark
              ? const Color(0xFFD6D0FF)
              : const Color(0xFF4B4A72),
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: brightness == Brightness.dark
              ? const Color(0xFFB9B0E8)
              : const Color(0xFF5D5B86),
        ),
      ),
      cardTheme: CardTheme(
        color: brightness == Brightness.dark
            ? const Color(0xFF171430)
            : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
