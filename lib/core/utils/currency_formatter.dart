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

  /// Mengurai teks angka (misalnya dari TextField) menjadi `int` bersih.
  /// Mengembalikan `null` jika tidak ada digit yang valid.
  static int? parseDigits(String rawInput) {
    final digitsOnly = rawInput.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return int.tryParse(digitsOnly);
  }
}
