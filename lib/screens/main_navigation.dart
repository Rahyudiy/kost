import 'package:flutter/material.dart';

import '../widgets/floating_glass_navbar.dart';
import 'beranda_screen.dart';
import 'daftar_screen.dart';
import 'form_expense_screen.dart';
import 'pengaturan_screen.dart';

/// Navigasi utama dengan 3 tab dan FloatingGlassNavbar melayang.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  static const List<FloatingNavItem> _navItems = [
    FloatingNavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Beranda',
    ),
    FloatingNavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Daftar',
    ),
    FloatingNavItem(
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
      label: 'Pengaturan',
    ),
  ];

  Future<void> _openAddExpense() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const FormExpenseScreen()),
    );
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BerandaScreen(
        onAddExpense: _openAddExpense,
        onOpenDaftar: () => _selectTab(1),
        onOpenPengaturan: () => _selectTab(2),
      ),
      const DaftarScreen(),
      const PengaturanScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: FloatingGlassNavbar(
        currentIndex: _currentIndex,
        onTap: _selectTab,
        items: _navItems,
      ),
    );
  }
}
