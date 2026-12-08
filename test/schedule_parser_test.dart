import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku/core/utils/ocr_layout.dart';
import 'package:tugasku/core/utils/schedule_parser.dart';

void main() {
  test('ScheduleParser membaca hari, jam, ruang, dan nama mata kuliah', () {
    final result = ScheduleParser.parse([
      'Senin',
      '08.00-10.30 Pemrograman Mobile Lab 2',
      'Selasa 13.00 – 15.00 Jaringan Komputer R.204',
      'Rabu 15.3? Metodologi Penelitian R110',
    ]);

    expect(result.length, 3);

    final a = result[0].course;
    expect(a.name, 'Pemrograman Mobile');
    expect(a.day, 1);
    expect(a.start, '08:00');
    expect(a.end, '10:30');
    expect(a.room, 'Lab 2');
    expect(result[0].warning, isNull);

    final b = result[1].course;
    expect(b.name, 'Jaringan Komputer');
    expect(b.day, 2);
    expect(b.room, 'R.204');

    // Jam tidak terbaca -> ditandai dan TIDAK dicentang otomatis.
    expect(result[2].course.day, 3);
    expect(result[2].warning, isNotNull);
    expect(result[2].selected, isFalse);
  });

  test('Format KRS: kode, SKS, kelas dipisahkan dari nama; dosen terpisah', () {
    final r = ScheduleParser.parse([
      'No Kode Mata Kuliah SKS Kelas Hari Jam Ruang Dosen',
      '1 IF1234 Pemrograman Mobile 3 A Senin 08:00-10:30 R.201 Dr. Budi Santoso, M.Kom',
      '2 IF2210 Basis Data 3 B Selasa 10.OO - 12.30 Lab 3 Ir. Siti, M.T.',
      '3 MK101 Kalkulus I 2 A Rabu 13.00 s/d 14.40 Ruang A12',
    ]);
    expect(r.length, 3);
    expect(r[0].course.name, 'Pemrograman Mobile');
    expect(r[0].course.room, 'R.201');
    expect(r[0].course.lecturer, startsWith('Dr. Budi'));
    expect(r[1].course.start, '10:00'); // "10.OO" salah baca OCR dibetulkan
    expect(r[1].course.end, '12:30');
    expect(r[1].course.room, 'Lab 3');
    expect(r[2].course.name, 'Kalkulus I'); // angka romawi tidak ikut terhapus
    expect(r[2].course.day, 3);
  });

  test('Hari sebagai judul, nama & ruang di baris terpisah', () {
    final r = ScheduleParser.parse([
      'Jadwal Kuliah Semester Ganjil 2026',
      'SENIN',
      '07.30 - 09.10 Algoritma dan Pemrograman',
      'R.101',
      'KAMIS',
      '13.00 - 15.30',
      'Sistem Operasi',
      'R.202',
    ]);
    expect(r.length, 2);
    expect(r[0].course.room, 'R.101');
    expect(r[1].course.name, 'Sistem Operasi');
    expect(r[1].course.day, 4);
    expect(r[1].course.room, 'R.202');
  });

  test('OcrLayout menggabungkan sel tabel yang sejajar menjadi satu baris', () {
    final rows = OcrLayout.toRows(const [
      OcrLine('Pemrograman Mobile', left: 300, top: 100, right: 500, bottom: 130),
      OcrLine('Senin', left: 20, top: 102, right: 90, bottom: 128),
      OcrLine('08.00-10.30', left: 130, top: 99, right: 260, bottom: 131),
      OcrLine('R.201', left: 560, top: 101, right: 620, bottom: 129),
      OcrLine('Selasa', left: 20, top: 160, right: 90, bottom: 188),
      OcrLine('10.00-12.00', left: 130, top: 158, right: 260, bottom: 190),
      OcrLine('Jaringan Komputer', left: 300, top: 161, right: 500, bottom: 189),
    ]);
    expect(rows, [
      'Senin 08.00-10.30 Pemrograman Mobile R.201',
      'Selasa 10.00-12.00 Jaringan Komputer',
    ]);
    final parsed = ScheduleParser.parse(rows);
    expect(parsed.length, 2);
    expect(parsed[1].course.name, 'Jaringan Komputer');
  });
}
