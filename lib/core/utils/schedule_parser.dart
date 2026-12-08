import '../../data/models/course.dart';

/// Satu mata kuliah hasil pembacaan OCR yang masih bisa dikoreksi pengguna.
class ParsedCourse {
  ParsedCourse({required this.course, this.warning, this.selected = true});
  Course course;
  String? warning;
  bool selected;
}

class ImportResult {
  const ImportResult(this.imagePath, this.drafts);
  final String imagePath;
  final List<ParsedCourse> drafts;
}

/// Mengubah baris-baris teks hasil OCR menjadi daftar mata kuliah.
class ScheduleParser {
  // ---------------------------------------------------------------- hari
  static final _dayRe = RegExp(
      r"\b(senin|selasa|rabu|kamis|jum['’`]?\s?at|sabtu|minggu|ahad)\b",
      caseSensitive: false);
  static const _dayAbbr = {'sen', 'sel', 'rab', 'kam', 'jum', 'sab', 'min'};

  static int? _dayFromWord(String w) {
    final s = w.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (s.startsWith('sen')) return 1;
    if (s.startsWith('sel')) return 2;
    if (s.startsWith('rab')) return 3;
    if (s.startsWith('kam')) return 4;
    if (s.startsWith('jum')) return 5;
    if (s.startsWith('sab')) return 6;
    if (s.startsWith('min') || s.startsWith('aha')) return 7;
    return null;
  }

  static String _firstLetters(String text) {
    final first = text.trim().split(RegExp(r'\s+')).first;
    return first.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  }

  static int? _dayOf(String text) {
    final m = _dayRe.firstMatch(text);
    if (m != null) return _dayFromWord(m.group(1)!);
    final first = _firstLetters(text);
    return _dayAbbr.contains(first) ? _dayFromWord(first) : null;
  }

  static String _removeDay(String text) {
    if (_dayRe.hasMatch(text)) return text.replaceAll(_dayRe, ' ');
    final parts = text.trim().split(RegExp(r'\s+'));
    if (parts.isNotEmpty && _dayAbbr.contains(_firstLetters(text))) {
      return parts.skip(1).join(' ');
    }
    return text;
  }

  // ----------------------------------------------------------------- jam
  static const _t = r'(\d{1,2})\s*[.:;,]\s*(\d{2})';
  static final _rangeRe = RegExp(
      '(?<!\\d)$_t\\s*(?:-|–|—|~|_|=|s/d|s\\.d\\.?|sd|sampai|hingga)\\s*$_t(?!\\d)',
      caseSensitive: false);
  static final _compactRangeRe = RegExp(
      r'(?<!\d)([01]\d|2[0-3])([0-5]\d)\s*(?:-|–|—)\s*([01]\d|2[0-3])([0-5]\d)(?!\d)');
  static final _singleRe = RegExp('(?<!\\d)$_t(?!\\d)');

  /// OCR sering salah baca angka pada jam: "O8.OO" -> "08.00", "l0.30" -> "10.30".
  static final _fuzzyTime =
      RegExp(r'(?<![A-Za-z0-9])[0-9OolI]{1,2}\s*[.:;,]\s*[0-9OolI]{2}(?![A-Za-z0-9])');

  static String _fixTimes(String s) => s.replaceAllMapped(_fuzzyTime, (m) {
        final t = m.group(0)!;
        if (!RegExp(r'\d').hasMatch(t)) return t;
        return t.replaceAll(RegExp('[Oo]'), '0').replaceAll(RegExp('[lI]'), '1');
      });

  static String? _hm(String h, String m) {
    final hh = int.tryParse(h), mm = int.tryParse(m);
    if (hh == null || mm == null || hh > 23 || mm > 59) return null;
    return '${hh.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';
  }

  static int _minutes(String hm) {
    final p = hm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static String _addMinutes(String hm, int add) {
    final total = (_minutes(hm) + add) % (24 * 60);
    return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
  }

  static ({String? start, String? end, String? warning, String rest}) _extractTime(
      String line) {
    for (final re in [_rangeRe, _compactRangeRe]) {
      final m = re.firstMatch(line);
      if (m == null) continue;
      final s = _hm(m.group(1)!, m.group(2)!);
      var e = _hm(m.group(3)!, m.group(4)!);
      if (s == null || e == null) continue;
      String? warning;
      if (_minutes(e) <= _minutes(s)) {
        e = _addMinutes(s, 100);
        warning = 'Jam selesai tidak valid, mohon periksa';
      }
      return (
        start: s,
        end: e,
        warning: warning,
        rest: line.replaceRange(m.start, m.end, ' '),
      );
    }
    final m = _singleRe.firstMatch(line);
    final s = m == null ? null : _hm(m.group(1)!, m.group(2)!);
    if (m != null && s != null) {
      return (
        start: s,
        end: _addMinutes(s, 100),
        warning: 'Jam selesai diperkirakan, mohon periksa',
        rest: line.replaceRange(m.start, m.end, ' '),
      );
    }
    return (start: null, end: null, warning: null, rest: line);
  }

  // ---------------------------------------------------------------- ruang
  static final _roomRe = RegExp(
      r'\b(?:ruang(?:an)?|lab(?:oratorium)?|gedung|gd|r)\.?\s*(?:[A-Za-z]{1,2}[.\-]?\s?)?\d{1,4}(?:[.\-]\d{1,3})?[A-Za-z]?(?![A-Za-z0-9])',
      caseSensitive: false);

  static (String?, String) _splitRoom(String text) {
    final r = _roomRe.firstMatch(text);
    if (r == null) return (null, text);
    return (r.group(0)!.trim(), text.replaceRange(r.start, r.end, ' '));
  }

  // ----------------------------------------------------------------- nama
  static final _codeRe = RegExp(r'\b[A-Z]{2,4}[\s\-]?\d{3,5}\b');
  static final _sksRe = RegExp(r'\b\d\s*sks\b', caseSensitive: false);
  static final _classRe = RegExp(r'\bkelas\s*[A-Za-z0-9]\b', caseSensitive: false);
  static final _lecturerRe = RegExp(r'\b(?:Prof|Dr|Drs|Dra|Ir)\b\.?|,');

  static String _tidy(String s) {
    var t = s.replaceAll(RegExp(r'[|_\[\]{}<>;:"“”]'), ' ');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    t = t.replaceFirst(RegExp(r'^[\d\W]+'), '').trim(); // buang angka/tanda di awal
    return t.replaceFirst(RegExp(r'[\s\-–,.]+$'), '');
  }

  /// Memisahkan nama mata kuliah dari kode, SKS, kelas, dan nama dosen.
  static (String, String) _cleanName(String raw) {
    var t = raw
        .replaceAll(_codeRe, ' ')
        .replaceAll(_sksRe, ' ')
        .replaceAll(_classRe, ' ');
    var lecturer = '';
    final m = _lecturerRe.firstMatch(t);
    if (m != null) {
      final head = _tidy(t.substring(0, m.start));
      if (head.length >= 3) {
        lecturer = _tidy(t.substring(m.start));
        t = head;
      }
    }
    var name = _tidy(t);
    // Kode kelas di ujung nama ("Basis Data A", "Mobile 3 A"). I/V/X dikecualikan
    // karena sering dipakai sebagai angka romawi ("Kalkulus I").
    name = name.replaceFirst(RegExp(r'(\s+\d)?\s+[A-HJ-UW-Z]$'), '');
    return (name, lecturer);
  }

  static final _headerStop = RegExp(
      r'jadwal|semester|tahun ajaran|tahun akademik|kartu rencana|\bkrs\b|mahasiswa|\bnim\b|fakultas|universitas|program studi',
      caseSensitive: false);
  static final _headerWord = RegExp(
      r'\b(hari|jam|waktu|ruang|dosen|kelas|sks|kode|no|nama|mata kuliah|matkul)\b',
      caseSensitive: false);

  static bool _isHeader(String text) =>
      _headerStop.hasMatch(text) || _headerWord.allMatches(text).length >= 2;

  // ---------------------------------------------------------------- parse
  static List<ParsedCourse> parse(List<String> rawLines) {
    final lines =
        rawLines.map((l) => _fixTimes(l.trim())).where((l) => l.isNotEmpty).toList();
    final out = <ParsedCourse>[];
    int? currentDay;
    String? pendingName; // nama yang muncul di baris sebelum baris jamnya

    for (var i = 0; i < lines.length; i++) {
      var line = lines[i];
      final dayHere = _dayOf(line);
      if (dayHere != null) {
        currentDay = dayHere;
        line = _removeDay(line);
      }

      final time = _extractTime(line);
      var start = time.start;
      var end = time.end;
      var warning = time.warning;
      var timeMissing = false;
      line = time.rest;

      var (room, rest) = _splitRoom(line);
      var (name, lecturer) = _cleanName(rest);

      if (start == null) {
        if (dayHere != null) {
          pendingName = null;
          // Baris berisi hari + nama tetapi jam tidak terbaca: tampilkan dengan peringatan.
          if (name.length < 3 || _isHeader(name)) continue;
          start = '08:00';
          end = '09:40';
          warning = 'Jam tidak terbaca, mohon periksa';
          timeMissing = true;
        } else {
          if (name.length < 3 && room != null && out.isNotEmpty && out.last.course.room.isEmpty) {
            // Baris yang hanya berisi ruang milik mata kuliah sebelumnya.
            out.last.course = out.last.course.copyWith(room: room);
          } else if (name.length >= 3 && !_isHeader(name)) {
            pendingName = name;
          }
          continue;
        }
      }

      // Nama mungkin berada di baris berikutnya (atau sebelumnya).
      if (name.length < 3) {
        String? candidate;
        if (i + 1 < lines.length) {
          final next = lines[i + 1];
          if (_rangeRe.firstMatch(next) == null &&
              _compactRangeRe.firstMatch(next) == null &&
              _singleRe.firstMatch(next) == null &&
              _dayOf(next) == null) {
            final (r2, rest2) = _splitRoom(next);
            final (n2, l2) = _cleanName(rest2);
            if (n2.length >= 3 && !_isHeader(n2)) {
              candidate = n2;
              room ??= r2;
              if (lecturer.isEmpty) lecturer = l2;
              i++;
            } else if (n2.length < 3 && r2 != null) {
              room ??= r2; // baris berikutnya hanya ruang
              i++;
            }
          }
        }
        candidate ??= pendingName;
        if (candidate != null) name = candidate;
      }
      pendingName = null;
      if (name.length < 3) continue;

      var selected = !timeMissing;
      if (currentDay == null) {
        warning ??= 'Hari tidak terbaca, mohon periksa';
        selected = false;
      }
      out.add(ParsedCourse(
        course: Course(
          userId: 0,
          name: name,
          day: currentDay ?? 1,
          start: start,
          end: end ?? _addMinutes(start, 100),
          room: room ?? '',
          lecturer: lecturer,
        ),
        warning: warning,
        selected: selected,
      ));
    }
    return out;
  }

  /// Memilih hasil parsing terbaik dari beberapa kandidat (mis. baris tergabung
  /// vs baris asli). Hasil tanpa peringatan bernilai lebih tinggi.
  static List<ParsedCourse> best(List<List<ParsedCourse>> candidates) {
    int score(List<ParsedCourse> l) =>
        l.fold(0, (s, c) => s + (c.warning == null ? 3 : 1));
    var top = candidates.first;
    for (final c in candidates.skip(1)) {
      if (score(c) > score(top)) top = c;
    }
    return top;
  }
}
