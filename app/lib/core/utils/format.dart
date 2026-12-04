import 'package:flutter/services.dart';

/// Format tampilan angka dan waktu (Bahasa Indonesia).
abstract final class Fmt {
  static const List<String> _months = [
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

  static const List<String> _monthsLong = [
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

  /// "13 November 2026".
  static String date(DateTime t) =>
      '${t.day} ${_monthsLong[t.month - 1]} ${t.year}';

  /// "baru saja", "5 mnt", "3 jam", "2 hari", lalu "12 Nov".
  static String relative(DateTime time, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(time);
    if (diff.inMinutes < 1) {
      return 'baru saja';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} mnt';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} jam';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} hari';
    }
    return '${time.day} ${_months[time.month - 1]}';
  }

  /// "baru saja", "5 mnt lalu", "3 jam lalu", "2 hari lalu", lalu "12 Nov".
  static String ago(DateTime time, {DateTime? now}) {
    final r = relative(time, now: now);
    final diff = (now ?? DateTime.now()).difference(time);
    return (diff.inMinutes < 1 || diff.inDays >= 7) ? r : '$r lalu';
  }

  /// Sisa waktu: "20 mnt lagi", "5 jam lagi", "3 hari lagi".
  static String remaining(Duration d) {
    if (d.inMinutes < 60) {
      return '${d.inMinutes < 1 ? 1 : d.inMinutes} mnt lagi';
    }
    if (d.inHours < 24) {
      return '${d.inHours} jam lagi';
    }
    return '${d.inDays} hari lagi';
  }

  /// 999 -> "999", 1500 -> "1,5rb", -2300 -> "-2,3rb".
  static String count(int n) {
    final abs = n.abs();
    if (abs < 1000) {
      return '$n';
    }
    final fixed = (abs / 1000).toStringAsFixed(1);
    final text = fixed.endsWith('.0')
        ? fixed.substring(0, fixed.length - 2)
        : fixed.replaceAll('.', ',');
    return '${n < 0 ? '-' : ''}${text}rb';
  }
}

// ---------------------------------------------------------------------------
// Format fitur Market / Chat / Notifikasi (fungsi tingkat atas).
// ---------------------------------------------------------------------------

String _group(String digits) {
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return buf.toString();
}

/// 145000 -> "Rp145.000" (titik pemisah ribuan, tanpa desimal).
String formatRp(num value) => 'Rp${_group(value.round().abs().toString())}';

/// 145000 -> "145.000"
String formatThousands(int value) => _group(value.abs().toString());

/// "145.000" -> 145000 (null jika kosong).
int? parseRupiah(String text) {
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

/// Memformat input harga otomatis: 10000 -> 10.000 (hanya angka bulat).
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > 9) digits = digits.substring(0, 9);
    final text = _group(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

const _monthsShortId = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String clock(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

String dateShort(DateTime t) => '${t.day} ${_monthsShortId[t.month - 1]} ${t.year}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String dayLabel(DateTime t) {
  final now = DateTime.now();
  if (sameDay(t, now)) return 'Hari ini';
  if (sameDay(t, now.subtract(const Duration(days: 1)))) return 'Kemarin';
  return dateShort(t);
}

/// Waktu singkat untuk daftar chat: jam / Kemarin / tanggal.
String listTime(DateTime t) {
  final now = DateTime.now();
  if (sameDay(t, now)) return clock(t);
  if (sameDay(t, now.subtract(const Duration(days: 1)))) return 'Kemarin';
  return '${t.day} ${_monthsShortId[t.month - 1]}';
}

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inSeconds < 60) return 'Baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays < 7) return '${d.inDays} hari lalu';
  return dateShort(t);
}

/// Sisa waktu menuju [until], mis. "2 hari 5 jam".
String remaining(DateTime until) {
  final d = until.difference(DateTime.now());
  if (d.isNegative || d.inMinutes < 1) return 'kurang dari 1 menit';
  if (d.inDays >= 1) {
    final h = d.inHours - d.inDays * 24;
    return h > 0 ? '${d.inDays} hari $h jam' : '${d.inDays} hari';
  }
  if (d.inHours >= 1) {
    final m = d.inMinutes - d.inHours * 60;
    return m > 0 ? '${d.inHours} jam $m mnt' : '${d.inHours} jam';
  }
  return '${d.inMinutes} menit';
}
