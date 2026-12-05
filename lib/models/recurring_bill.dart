import 'package:kost/utils/app_constants.dart';

/// Model data tagihan rutin bulanan anak kos (FR-03).
class RecurringBill {
  RecurringBill({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required int dueDay,
    List<String> paidMonths = const [],
  }) : dueDay = dueDay.clamp(1, 31),
       paidMonths = List<String>.unmodifiable(paidMonths);

  final String id;
  final String title;
  final double amount;
  final String category;
  final int dueDay;
  final List<String> paidMonths;

  bool isPaidForMonth(String monthKey) => paidMonths.contains(monthKey);

  RecurringBill copyWith({
    String? id,
    String? title,
    double? amount,
    String? category,
    int? dueDay,
    List<String>? paidMonths,
  }) {
    return RecurringBill(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      dueDay: dueDay ?? this.dueDay,
      paidMonths: paidMonths ?? this.paidMonths,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category,
      'dueDay': dueDay,
      'paidMonths': paidMonths,
    };
  }

  factory RecurringBill.fromJson(Map<String, dynamic> json) {
    final rawCategory = (json['category'] as String?) ?? '';
    final normalizedCategory = AppConstants.categoryNames.contains(rawCategory)
        ? rawCategory
        : AppConstants.getCategoryInfo(rawCategory).name;

    final rawPaidMonths = json['paidMonths'] as List<dynamic>? ?? const [];
    final parsedDueDay = (json['dueDay'] as num?)?.toInt() ?? 1;

    return RecurringBill(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      amount: ((json['amount'] as num?) ?? 0).toDouble(),
      category: normalizedCategory,
      dueDay: parsedDueDay.clamp(1, 31),
      paidMonths: rawPaidMonths.map((item) => item.toString()).toList(),
    );
  }
}
