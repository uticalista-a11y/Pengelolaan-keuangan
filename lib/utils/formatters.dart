import 'package:intl/intl.dart';

/// Utilitas pemformatan mata uang Rupiah dan tanggal untuk Money Track.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _fullMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Memformat nominal angka ke format Rupiah (contoh: Rp 1.500.000).
  static String formatRupiah(num amount) {
    return _rupiahFormat.format(amount);
  }

  /// Memformat nominal Rupiah bertanda untuk saldo bersih (contoh: - Rp 500.000).
  static String formatSignedRupiah(num amount) {
    if (amount < 0) {
      return '- ${_rupiahFormat.format(amount.abs())}';
    }
    return _rupiahFormat.format(amount);
  }

  /// Memformat nominal ringkas untuk sumbu grafik (contoh: 500 rb, 2,5 jt).
  static String formatCompactRupiah(double value) {
    final abs = value.abs();
    if (abs >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)} M';
    }
    if (abs >= 1000000) {
      final jt = value / 1000000;
      return '${jt == jt.roundToDouble() ? jt.toInt() : jt.toStringAsFixed(1)} jt';
    }
    if (abs >= 1000) {
      return '${(value / 1000).round()} rb';
    }
    return value.round().toString();
  }

  /// Memformat tanggal ke format ringkas Indonesia (contoh: 27 Des 2026).
  static String formatDate(DateTime date) {
    final month = _shortMonths[date.month - 1];
    return '${date.day.toString().padLeft(2, '0')} $month ${date.year}';
  }

  /// Mengembalikan nama bulan penuh Bahasa Indonesia (1-12).
  static String monthName(int month) => _fullMonths[month - 1];

  /// Memformat periode bulan dan tahun (contoh: Desember 2026).
  static String formatMonthYear(int year, int month) {
    return '${monthName(month)} $year';
  }
}
