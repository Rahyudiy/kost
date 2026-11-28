import 'package:intl/intl.dart';

/// Helper formatting mata uang Rupiah dan tanggal dalam locale Indonesia (`id_ID`).
class Formatters {
  Formatters._();

  static final NumberFormat _rupiahFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String rupiah(num amount) => _rupiahFormatter.format(amount);

  static String tanggalLengkap(DateTime date) =>
      DateFormat('EEEE, d MMM yyyy', 'id_ID').format(date);

  static String tanggalSingkat(DateTime date) =>
      DateFormat('d MMM yyyy', 'id_ID').format(date);

  static String bulanTahun(DateTime date) =>
      DateFormat('MMMM yyyy', 'id_ID').format(date);

  static String jamMenit(DateTime date) =>
      DateFormat('HH:mm', 'id_ID').format(date);
}
