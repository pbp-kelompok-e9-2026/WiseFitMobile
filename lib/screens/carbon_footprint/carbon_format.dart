/// Format angka tanpa paket `intl`.
///
/// Halaman user di web memakai format Inggris ("3,333" dan "1.6 kg"), sedangkan ruang
/// Analyzer memakai format Indonesia ("0,9 kg"). Parameter [id] memilih salah satunya.
String formatNumber(double value, {int decimals = 0, bool id = false}) {
  final fixed = value.toStringAsFixed(decimals);
  final negative = fixed.startsWith('-');
  final digits = negative ? fixed.substring(1) : fixed;
  final parts = digits.split('.');
  final whole = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(id ? '.' : ',');
    buffer.write(whole[i]);
  }
  final fraction = parts.length > 1 ? '${id ? ',' : '.'}${parts[1]}' : '';
  return '${negative ? '-' : ''}$buffer$fraction';
}

String formatKg(double value, {int decimals = 1, bool id = false}) =>
    '${formatNumber(value, decimals: decimals, id: id)} kg';

/// Teks angka untuk kolom input: tanpa nol di belakang koma (18.12, 25.7, 3).
String plainNumber(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toString();
}

/// Membaca angka dari input user. Koma diperlakukan sebagai pemisah desimal.
double? parseDecimal(String text) {
  final cleaned = text.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}

/// Jumlah angka di belakang pemisah desimal pada teks input.
int decimalPlaces(String text) {
  final cleaned = text.trim().replaceAll(',', '.');
  final dot = cleaned.indexOf('.');
  return dot < 0 ? 0 : cleaned.length - dot - 1;
}
