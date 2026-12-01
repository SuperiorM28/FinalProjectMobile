import 'package:intl/intl.dart';

/// Utilitas pemformatan mata uang Rupiah (IDR) untuk harga sewa dan tagihan.
abstract final class CurrencyFormatter {
  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  /// Mengubah angka bulat menjadi format Rupiah, contoh: `Rp 1.250.000`.
  static String formatRupiah(num amount) {
    return _rupiahFormat.format(amount);
  }

  /// Mengubah angka menjadi format ringkas akurat hingga 2 desimal,
  /// contoh: `Rp 1,85 jt`, `Rp 1,8 jt`, `Rp 2 jt`, `Rp 50 rb`.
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

  /// Mengurai teks angka (misalnya dari TextField) menjadi `int` bersih.
  /// Mengembalikan `null` jika tidak ada digit yang valid.
  static int? parseDigits(String rawInput) {
    final digitsOnly = rawInput.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return int.tryParse(digitsOnly);
  }
}
