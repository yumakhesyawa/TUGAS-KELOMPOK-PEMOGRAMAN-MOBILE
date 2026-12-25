/// Helper pemformatan mata uang Rupiah dan tanggal untuk tampilan yang konsisten.
class FormatHelper {
  FormatHelper._();

  static const List<String> _namaBulanPendek = [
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

  /// Memformat angka menjadi format Rupiah tanpa spasi, contoh: `Rp150.000`.
  static String formatRupiah(double value) {
    final isNegative = value < 0;
    final rounded = value.abs().round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < rounded.length; i++) {
      final reverseIndex = rounded.length - i;
      buffer.write(rounded[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${isNegative ? '-' : ''}Rp$buffer';
  }

  /// Mengubah [DateTime] menjadi format penyimpanan SQLite `yyyy-MM-dd`.
  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Mengubah string tanggal `yyyy-MM-dd` menjadi tampilan `dd MMM yyyy`.
  static String formatTanggalDisplay(String rawDate) {
    final parsed = DateTime.tryParse(rawDate);
    if (parsed == null) return rawDate;
    final day = parsed.day.toString().padLeft(2, '0');
    final month = _namaBulanPendek[parsed.month - 1];
    return '$day $month ${parsed.year}';
  }

  /// Mem-parsing input nominal Rupiah yang mungkin berisi titik/koma pemisah ribuan.
  /// Mengembalikan `null` jika tidak valid.
  static double? parseNominal(String rawInput) {
    final cleaned = rawInput
        .trim()
        .replaceAll('Rp', '')
        .replaceAll('rp', '')
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || value.isNaN || value.isInfinite) {
      return null;
    }
    return value;
  }
}
