import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'premium_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // Har safar "Tarix" tabiga o'tilganda ro'yxat yangilanishi uchun.
  int _historyVersion = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final pages = [
      DashboardScreen(onOpenPremium: () => setState(() => _index = 2)),
      HistoryScreen(key: ValueKey(_historyVersion)),
      const PremiumScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() {
          if (i == 1) _historyVersion++;
          _index = i;
        }),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: s.t('home')),
          NavigationDestination(
              icon: const Icon(Icons.history), selectedIcon: const Icon(Icons.history_rounded), label: s.t('history')),
          NavigationDestination(
              icon: const Icon(Icons.workspace_premium_outlined),
              selectedIcon: const Icon(Icons.workspace_premium),
              label: s.t('premium')),
          NavigationDestination(
              icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: s.t('profile')),
        ],
      ),
    );
  }
}
