/// Utilitas pemformatan tanggal dan bulan berbahasa Indonesia
/// tanpa bergantung pada inisialisasi locale asinkron saat pengujian unit.
abstract final class DateFormatter {
  static const List<String> _indonesianMonths = [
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

  /// Contoh hasil: `29 November 2026`.
  static String formatDate(DateTime date) {
    final monthName = _indonesianMonths[date.month - 1];
    return '${date.day} $monthName ${date.year}';
  }

  /// Contoh hasil: `29 Nov 2026, 16:45`.
  static String formatDateTime(DateTime date) {
    final monthName = _shortMonths[date.month - 1];
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day} $monthName ${date.year}, $hour:$minute';
  }

  /// Mengubah kode periode `'YYYY-MM'` (contoh `'2026-12'`) menjadi `'Desember 2026'`.
  static String formatYearMonth(String yearMonth) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return yearMonth;

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return yearMonth;
    }
    return '${_indonesianMonths[month - 1]} $year';
  }

  /// Menghasilkan kode bulan `'YYYY-MM'` dari objek [DateTime].
  static String toYearMonthKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }
}
