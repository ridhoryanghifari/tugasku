import 'dart:math' as math;

/// Satu baris teks hasil OCR beserta posisinya pada gambar.
/// (Dibuat terpisah dari ML Kit agar logikanya bisa diuji tanpa perangkat.)
class OcrLine {
  const OcrLine(
    this.text, {
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get height => math.max(bottom - top, 1);
  double get centerY => (top + bottom) / 2;
}

/// Menggabungkan potongan teks yang sejajar secara horizontal menjadi satu baris.
///
/// ML Kit membaca tabel sel demi sel, misalnya "Senin", "08.00-10.00",
/// "Pemrograman Mobile", "R.201" sebagai empat baris terpisah. Dengan
/// mengelompokkan berdasarkan posisi vertikal, keempatnya kembali menjadi
/// satu baris tabel: "Senin 08.00-10.00 Pemrograman Mobile R.201".
class OcrLayout {
  static List<String> toRows(List<OcrLine> lines) {
    final items = lines.where((l) => l.text.trim().isNotEmpty).toList()
      ..sort((a, b) => a.centerY.compareTo(b.centerY));

    final rows = <List<OcrLine>>[];
    for (final l in items) {
      if (rows.isNotEmpty && _sameRow(rows.last, l)) {
        rows.last.add(l);
      } else {
        rows.add([l]);
      }
    }

    return [
      for (final r in rows)
        (r..sort((a, b) => a.left.compareTo(b.left)))
            .map((e) => e.text.trim())
            .join(' '),
    ];
  }

  /// Urutan biasa dari atas ke bawah tanpa penggabungan (cadangan).
  static List<String> toLines(List<OcrLine> lines) {
    final items = lines.where((l) => l.text.trim().isNotEmpty).toList()
      ..sort((a, b) {
        final c = a.top.compareTo(b.top);
        return c != 0 ? c : a.left.compareTo(b.left);
      });
    return items.map((e) => e.text.trim()).toList();
  }

  static bool _sameRow(List<OcrLine> row, OcrLine l) {
    final top = row.map((e) => e.top).reduce((a, b) => a + b) / row.length;
    final bottom = row.map((e) => e.bottom).reduce((a, b) => a + b) / row.length;
    final overlap = math.min(bottom, l.bottom) - math.max(top, l.top);
    final minH = math.min(bottom - top, l.height);
    return minH > 0 && overlap >= 0.5 * minH;
  }
}
