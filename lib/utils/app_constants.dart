import 'package:flutter/material.dart';

/// Metadata statis untuk setiap kategori pengeluaran kos.
class ExpenseCategoryInfo {
  const ExpenseCategoryInfo({
    required this.name,
    required this.icon,
    required this.color,
  });

  final String name;
  final IconData icon;
  final Color color;
}

/// Konstanta aplikasi termasuk daftar kategori, warna chart, dan batas alert.
class AppConstants {
  AppConstants._();

  /// Threshold peringatan penggunaan budget (80%).
  static const double budgetAlertThreshold = 0.80;

  /// Default budget bulanan awal jika pengguna belum mengatur.
  static const double defaultMonthlyBudget = 1500000;

  static const List<ExpenseCategoryInfo> categories = [
    ExpenseCategoryInfo(
      name: 'Makanan & Minuman',
      icon: Icons.restaurant,
      color: Color(0xFFFF7043),
    ),
    ExpenseCategoryInfo(
      name: 'Sewa & Tagihan Kos',
      icon: Icons.home_work,
      color: Color(0xFF3F51B5),
    ),
    ExpenseCategoryInfo(
      name: 'Transportasi',
      icon: Icons.commute,
      color: Color(0xFF009688),
    ),
    ExpenseCategoryInfo(
      name: 'Kebutuhan Harian',
      icon: Icons.shopping_bag,
      color: Color(0xFF8E24AA),
    ),
    ExpenseCategoryInfo(
      name: 'Pulsa & Internet',
      icon: Icons.wifi,
      color: Color(0xFF039BE5),
    ),
    ExpenseCategoryInfo(
      name: 'Hiburan',
      icon: Icons.movie,
      color: Color(0xFFEC407A),
    ),
    ExpenseCategoryInfo(
      name: 'Lainnya',
      icon: Icons.more_horiz,
      color: Color(0xFF78909C),
    ),
  ];

  static List<String> get categoryNames =>
      categories.map((category) => category.name).toList();

  static ExpenseCategoryInfo getCategoryInfo(String categoryName) {
    return categories.firstWhere(
      (category) => category.name == categoryName,
      orElse: () => categories.last,
    );
  }

  static ExpenseCategoryInfo getCategoryConfig(String categoryName) =>
      getCategoryInfo(categoryName);

  static IconData getIcon(String categoryName) =>
      getCategoryInfo(categoryName).icon;

  static Color getColor(String categoryName) =>
      getCategoryInfo(categoryName).color;
}

/// Konstanta path aset gambar dan ikon aplikasi.
class AppAssets {
  AppAssets._();

  static const String imagesDir = 'assets/images';
  static const String iconsDir = 'assets/icons';

  static const String emptyState = '$imagesDir/empty_state.png';
  static const String appLogo = '$imagesDir/app_logo.png';
}
