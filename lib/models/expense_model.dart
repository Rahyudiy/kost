/// Model data untuk satu catatan pengeluaran harian.
class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.nominal,
    required this.kategori,
    required this.tanggal,
    required this.catatan,
  });

  final String id;
  final double nominal;
  final String kategori;
  final DateTime tanggal;
  final String catatan;

  ExpenseModel copyWith({
    String? id,
    double? nominal,
    String? kategori,
    DateTime? tanggal,
    String? catatan,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      nominal: nominal ?? this.nominal,
      kategori: kategori ?? this.kategori,
      tanggal: tanggal ?? this.tanggal,
      catatan: catatan ?? this.catatan,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nominal': nominal,
      'kategori': kategori,
      'tanggal': tanggal.toIso8601String(),
      'catatan': catatan,
    };
  }

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] as String,
      nominal: (json['nominal'] as num).toDouble(),
      kategori: json['kategori'] as String,
      tanggal: DateTime.parse(json['tanggal'] as String),
      catatan: (json['catatan'] as String?) ?? '',
    );
  }
}
