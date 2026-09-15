import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import 'services/offline_practice_service.dart';
import 'services/badge_service.dart';
import 'dashboard.dart';
import 'learn.dart';
import 'profile.dart';
import 'progress.dart';
import 'quizzes.dart';

class NavigationPage extends StatefulWidget {
  final int studentId;
  final String token;

  const NavigationPage({
    super.key,
    required this.studentId,
    required this.token,
  });

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;

  late final List<Widget> _pages;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pages = [
      DashboardScreen(
        studentId: widget.studentId,
        token: widget.token,
      ),
      LearnScreen(
        studentId: widget.studentId,
        token: widget.token,
      ),
      QuizzesScreen(
        token: widget.token,
      ),
      ProgressScreen(
        token: widget.token,
      ),
      ProfileScreen(
        studentId: widget.studentId,
        token: widget.token,
      ),
    ];

    _syncPendingPractice();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
          (_) => _syncPendingPractice(),
        );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncPendingPractice();
    }
  }

  Future<void> _syncPendingPractice() async {
    await OfflinePracticeService.instance.synchronize(
      studentId: widget.studentId,
      token: widget.token,
    );
    await BadgeService.instance.synchronize(
      studentId: widget.studentId,
      token: widget.token,
    );
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFBFAF5),
          border: Border(
            top: BorderSide(
              color: Color(0xFFE6E0D5),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _onItemTapped,
            type: BottomNavigationBarType.fixed,
            backgroundColor: const Color(0xFFFBFAF5),
            elevation: 0,
            selectedItemColor: const Color(0xFF245E68),
            unselectedItemColor: const Color(0xFF77716C),
            selectedLabelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(
                  Icons.home_outlined,
                  size: 25,
                ),
                activeIcon: Icon(
                  Icons.home_rounded,
                  size: 25,
                ),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(
                  Icons.menu_book_outlined,
                  size: 25,
                ),
                activeIcon: Icon(
                  Icons.menu_book_rounded,
                  size: 25,
                ),
                label: 'Learn',
              ),
              BottomNavigationBarItem(
                icon: Icon(
                  Icons.workspace_premium_outlined,
                  size: 25,
                ),
                activeIcon: Icon(
                  Icons.workspace_premium_rounded,
                  size: 25,
                ),
                label: 'Quizzes',
              ),
              BottomNavigationBarItem(
                icon: Icon(
                  Icons.bar_chart_outlined,
                  size: 25,
                ),
                activeIcon: Icon(
                  Icons.bar_chart_rounded,
                  size: 25,
                ),
                label: 'Progress',
              ),
              BottomNavigationBarItem(
                icon: Icon(
                  Icons.person_outline_rounded,
                  size: 25,
                ),
                activeIcon: Icon(
                  Icons.person_rounded,
                  size: 25,
                ),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
