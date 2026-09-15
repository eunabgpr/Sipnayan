import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'learn/models/user.dart';
import 'screens/login.dart';
import 'services/offline_practice_service.dart';
import 'services/badge_service.dart';
import 'theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(UserAdapter());
  }

  await Hive.openBox<User>('users');
  await OfflinePracticeService.instance.initialize();
  await BadgeService.instance.initialize();

  runApp(const SipnayanApp());
}

class SipnayanApp extends StatefulWidget {
  const SipnayanApp({super.key});

  static SipnayanAppState? of(BuildContext context) {
    return context.findAncestorStateOfType<SipnayanAppState>();
  }

  @override
  State<SipnayanApp> createState() => SipnayanAppState();
}

class SipnayanAppState extends State<SipnayanApp> {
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
      builder: (context, mode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'XLNS',
          themeMode: mode,
          theme: _buildTheme(
            lightScheme,
            Brightness.light,
          ),
          darkTheme: _buildTheme(
            darkScheme,
            Brightness.dark,
          ),
          home: const LoginScreen(),
        );
      },
    );
  }

  ThemeData _buildTheme(
    ColorScheme scheme,
    Brightness brightness,
  ) {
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
      cardTheme: CardThemeData(
        color: brightness == Brightness.dark
            ? const Color(0xFF171430)
            : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    );
  }
}
