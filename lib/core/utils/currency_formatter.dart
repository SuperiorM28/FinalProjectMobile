import 'package:intl/intl.dart';

abstract final class CurrencyFormatter {
  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String formatRupiah(num amount) {
    return _rupiahFormat.format(amount);
  }

  static String formatCompactRupiah(num amount) {
    String formatDecimal(double value) {
      final fixed = value.toStringAsFixed(2);
      final trimmed = fixed
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');
      return trimmed.replaceAll('.', ',');
    }

    if (amount >= 1000000000) {
      return 'Rp ${formatDecimal(amount / 1000000000)} M';
    } else if (amount >= 1000000) {
      return 'Rp ${formatDecimal(amount / 1000000)} jt';
    } else if (amount >= 1000) {
      return 'Rp ${formatDecimal(amount / 1000)} rb';
    }
    return formatRupiah(amount);
  }

  static int? parseDigits(String rawInput) {
    final digitsOnly = rawInput.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return int.tryParse(digitsOnly);
  }
}
