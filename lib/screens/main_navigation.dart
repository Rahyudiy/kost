import 'package:flutter/material.dart';

import 'beranda_screen.dart';
import 'daftar_screen.dart';
import 'form_expense_screen.dart';
import 'pengaturan_screen.dart';

/// Navigasi utama dengan 3 tab BottomNavigationBar dan FloatingActionButton tambah transaksi.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  static const List<String> _titles = [
    'Ringkasan Kos',
    'Daftar Pengeluaran',
    'Pengaturan Budget',
  ];

  static const List<Widget> _pages = [
    BerandaScreen(),
    DaftarScreen(),
    PengaturanScreen(),
  ];

  Future<void> _openAddExpense() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const FormExpenseScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_currentIndex])),
      body: IndexedStack(index: _currentIndex, children: _pages),
      floatingActionButton: _currentIndex == 2
          ? null
          : FloatingActionButton(
              onPressed: _openAddExpense,
              tooltip: 'Tambah Pengeluaran',
              child: const Icon(Icons.add),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_outlined),
            activeIcon: Icon(Icons.list_alt),
            label: 'Daftar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
