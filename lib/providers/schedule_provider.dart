import 'package:flutter/foundation.dart';

import '../core/utils/date_helper.dart';
import '../data/models/course.dart';
import '../data/repositories/course_repository.dart';
import '../services/notification_service.dart';

class ScheduleProvider extends ChangeNotifier {
  ScheduleProvider(this._repo);
  final CourseRepository _repo;

  int? _userId;
  List<Course> _courses = [];
  List<Course> get courses => _courses;

  int? _focusDay;

  /// Hari mata kuliah yang baru ditambahkan; layar jadwal pindah ke hari ini
  /// satu kali agar data baru langsung terlihat.
  int? takeFocusDay() {
    final d = _focusDay;
    _focusDay = null;
    return d;
  }

  void setUser(int? id) {
    if (id == _userId) return;
    _userId = id;
    _courses = [];
    Future.microtask(load);
  }

  Future<void> load() async {
    _courses = _userId == null ? [] : await _repo.getAll(_userId!);
    notifyListeners();
    for (final c in _courses) {
      await NotificationService.scheduleCourse(c);
    }
  }

  Future<void> rescheduleNotifications() async {
    for (final c in _courses) {
      await NotificationService.scheduleCourse(c);
    }
  }

  void _sort() => _courses.sort((a, b) {
        final byDay = a.day.compareTo(b.day);
        return byDay != 0 ? byDay : a.start.compareTo(b.start);
      });

  /// Mata kuliah lain pada hari yang sama dengan jam yang saling tumpang tindih.
  List<Course> conflictsWith(Course c) {
    final s = DateHelper.toMinutes(DateHelper.strToTime(c.start));
    final e = DateHelper.toMinutes(DateHelper.strToTime(c.end));
    return _courses.where((x) {
      if (x.id != null && x.id == c.id) return false;
      if (x.day != c.day) return false;
      final xs = DateHelper.toMinutes(DateHelper.strToTime(x.start));
      final xe = DateHelper.toMinutes(DateHelper.strToTime(x.end));
      return s < xe && xs < e;
    }).toList();
  }

  bool _isDuplicate(Course c) => _courses.any((x) =>
      x.day == c.day &&
      x.start == c.start &&
      x.name.toLowerCase() == c.name.toLowerCase());

  Future<void> add(Course c) async {
    final id = await _repo.insert(c);
    final saved = c.copyWith(id: id);
    _courses = [..._courses, saved];
    _sort();
    _focusDay = saved.day;
    notifyListeners();
    await NotificationService.scheduleCourse(saved);
  }

  /// Dipakai oleh fitur impor jadwal dari foto. Mengembalikan jumlah yang
  /// benar-benar disimpan (mata kuliah yang sudah ada dilewati).
  Future<int> addAll(List<Course> list) async {
    var added = 0;
    int? firstDay;
    for (final c in list) {
      if (_isDuplicate(c)) continue;
      final id = await _repo.insert(c);
      final saved = c.copyWith(id: id);
      _courses = [..._courses, saved];
      added++;
      firstDay ??= saved.day;
      await NotificationService.scheduleCourse(saved);
    }
    _sort();
    if (firstDay != null) _focusDay = firstDay;
    notifyListeners();
    return added;
  }

  Future<void> update(Course c) async {
    await _repo.update(c);
    _courses = [for (final x in _courses) x.id == c.id ? c : x];
    _sort();
    _focusDay = c.day;
    notifyListeners();
    await NotificationService.scheduleCourse(c);
  }

  Future<void> toggleReminder(Course c) => update(c.copyWith(reminder: !c.reminder));

  /// Daftar di memori diperbarui lebih dulu (sinkron) supaya widget Dismissible
  /// langsung hilang dari pohon widget; penghapusan di database menyusul.
  Future<void> delete(int id) async {
    _courses = _courses.where((c) => c.id != id).toList();
    notifyListeners();
    await NotificationService.cancelCourse(id);
    await _repo.delete(id);
  }

  Future<void> deleteAll() async {
    final old = _courses;
    _courses = [];
    notifyListeners();
    for (final c in old) {
      if (c.id != null) await NotificationService.cancelCourse(c.id!);
    }
    if (_userId != null) await _repo.deleteAll(_userId!);
  }

  Course? byId(int id) {
    for (final c in _courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Course> coursesOn(int day) => _courses.where((c) => c.day == day).toList();
  List<Course> get today => coursesOn(DateTime.now().weekday);
  List<String> get names => _courses.map((c) => c.name).toSet().toList();
}
