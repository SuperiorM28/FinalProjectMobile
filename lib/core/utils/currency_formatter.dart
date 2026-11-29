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

  /// Mengubah angka menjadi format ringkas, contoh: `Rp 24,5 jt`, `Rp 3,2 jt`.
  static String formatCompactRupiah(num amount) {
    if (amount >= 1000000000) {
      final val =
          (amount / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
      final clean = val.endsWith(',0') ? val.substring(0, val.length - 2) : val;
      return 'Rp $clean M';
    } else if (amount >= 1000000) {
      final val = (amount / 1000000).toStringAsFixed(1).replaceAll('.', ',');
      final clean = val.endsWith(',0') ? val.substring(0, val.length - 2) : val;
      return 'Rp $clean jt';
    } else if (amount >= 1000) {
      final val = (amount / 1000).toStringAsFixed(1).replaceAll('.', ',');
      final clean = val.endsWith(',0') ? val.substring(0, val.length - 2) : val;
      return 'Rp $clean rb';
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
