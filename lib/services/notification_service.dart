import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants/app_constants.dart';
import '../core/utils/date_helper.dart';
import '../data/models/course.dart';
import '../data/models/notification_settings.dart';
import '../data/models/task.dart';

/// Notifikasi lokal untuk pengingat tenggat tugas/ujian dan jadwal kuliah.
/// Semua penjadwalan mengikuti [settings] (saklar & waktu yang diatur pengguna).
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Pengaturan aktif. Diisi saat [init] dan diubah dari layar pengaturan.
  static NotificationSettings settings = const NotificationSettings();

  /// False di platform yang tidak mendukung (web/desktop) atau bila gagal init.
  static bool get isReady => _ready;

  static const _dailyId = 2000000;
  static const _testId = 2000001;
  static int _courseNotifId(int courseId) => 1000000 + courseId;

  static const _channel = AndroidNotificationChannel(
    AppConstants.notifChannelId,
    AppConstants.notifChannelName,
    description: 'Pengingat tugas, ujian, dan jadwal kuliah',
    importance: Importance.high,
  );

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      AppConstants.notifChannelId,
      AppConstants.notifChannelName,
      channelDescription: 'Pengingat tugas, ujian, dan jadwal kuliah',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  /// WIB/WITA/WIT mengikuti zona waktu perangkat; selain itu pakai zona tetap.
  static String _zoneName() {
    final off = DateTime.now().timeZoneOffset;
    if (off.inMinutes % 60 != 0) return AppConstants.timeZone;
    switch (off.inHours) {
      case 7:
        return 'Asia/Jakarta';
      case 8:
        return 'Asia/Makassar';
      case 9:
        return 'Asia/Jayapura';
      case 0:
        return 'Etc/GMT';
      default:
        final h = off.inHours;
        return 'Etc/GMT${h > 0 ? '-' : '+'}${h.abs()}';
    }
  }

  static Future<void> init() async {
    try {
      settings = await NotificationSettings.load();
    } catch (e) {
      debugPrint('Gagal memuat pengaturan notifikasi: $e');
    }
    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation(_zoneName()));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation(AppConstants.timeZone));
      }
      const init = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await _plugin.initialize(init);
      _ready = true;
      await _android?.createNotificationChannel(_channel);
      await requestPermission();
      await scheduleDaily();
    } catch (e) {
      _ready = false;
      debugPrint('Notifikasi tidak aktif: $e');
    }
  }

  // ------------------------------------------------------------ izin

  static Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final a = await _android?.requestNotificationsPermission();
      final i = await _ios?.requestPermissions(alert: true, badge: true, sound: true);
      return a ?? i ?? true;
    } catch (e) {
      debugPrint('Gagal meminta izin notifikasi: $e');
      return false;
    }
  }

  /// Apakah notifikasi diizinkan di pengaturan perangkat.
  static Future<bool> isAllowed() async {
    if (!_ready) return false;
    try {
      return await _android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Android 12+: alarm tepat waktu harus diizinkan pengguna.
  static Future<bool> canScheduleExact() async {
    try {
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestExactAlarm() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Gagal meminta izin alarm: $e');
    }
  }

  static Future<AndroidScheduleMode> _mode() async {
    try {
      if (await _android?.canScheduleExactNotifications() ?? false) {
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (_) {}
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  // ------------------------------------------------------- pembatalan

  static Future<void> cancel(int id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('Gagal membatalkan notifikasi: $e');
    }
  }

  static Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Gagal membatalkan semua notifikasi: $e');
    }
  }

  static Future<void> cancelCourse(int courseId) => cancel(_courseNotifId(courseId));

  /// Jumlah pengingat yang sedang terjadwal (untuk ditampilkan di pengaturan).
  static Future<int> pendingCount() async {
    if (!_ready) return 0;
    try {
      return (await _plugin.pendingNotificationRequests()).length;
    } catch (_) {
      return 0;
    }
  }

  // ------------------------------------------------------ penjadwalan

  /// Pengingat tugas/ujian sesuai `taskLeadMinutes`. Bila waktunya sudah lewat
  /// tetapi tenggat belum, dipakai 1 jam sebelum tenggat.
  static Future<void> scheduleTask(Task t) async {
    if (!_ready || t.id == null) return;
    try {
      await _plugin.cancel(t.id!);
      final s = settings;
      if (!s.enabled || !s.taskEnabled || t.done || !t.reminder) return;

      final now = DateTime.now();
      var when = t.due.subtract(Duration(minutes: s.taskLeadMinutes));
      if (!when.isAfter(now) && s.taskLeadMinutes > 60) {
        when = t.due.subtract(const Duration(hours: 1));
      }
      if (!when.isAfter(now)) return;

      final due = DateFormat('EEEE, d MMM y · HH:mm', 'id_ID').format(t.due);
      await _plugin.zonedSchedule(
        t.id!,
        '${t.type.label}: ${t.title}',
        'Tenggat $due${t.courseName.isEmpty ? '' : ' · ${t.courseName}'}',
        tz.TZDateTime.from(when, tz.local),
        _details,
        androidScheduleMode: await _mode(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Gagal menjadwalkan tugas: $e');
    }
  }

  /// Pengingat mingguan sebelum kuliah dimulai sesuai `courseLeadMinutes`.
  static Future<void> scheduleCourse(Course c) async {
    if (!_ready || c.id == null) return;
    try {
      final nid = _courseNotifId(c.id!);
      await _plugin.cancel(nid);
      final s = settings;
      if (!s.enabled || !s.courseEnabled || !c.reminder) return;

      final st = DateHelper.strToTime(c.start);
      // 1 Jan 2024 adalah hari Senin, sehingga (day - 1) memberi hari yang tepat.
      final r = DateTime(2024, 1, c.day, st.hour, st.minute)
          .subtract(Duration(minutes: s.courseLeadMinutes));
      final now = tz.TZDateTime.now(tz.local);
      var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, r.hour, r.minute);
      while (next.weekday != r.weekday || next.isBefore(now)) {
        next = next.add(const Duration(days: 1));
      }
      final lead = s.courseLeadMinutes;
      await _plugin.zonedSchedule(
        nid,
        'Kuliah ${c.name}',
        '${lead == 0 ? 'Mulai sekarang' : 'Mulai ${c.start}'}'
            '${c.room.isEmpty ? '' : ' di ${c.room}'}',
        next,
        _details,
        androidScheduleMode: await _mode(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    } catch (e) {
      debugPrint('Gagal menjadwalkan kuliah: $e');
    }
  }

  /// Pengingat harian pada jam pilihan pengguna.
  static Future<void> scheduleDaily() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(_dailyId);
      final s = settings;
      if (!s.enabled || !s.dailyEnabled) return;

      final now = tz.TZDateTime.now(tz.local);
      var next = tz.TZDateTime(
          tz.local, now.year, now.month, now.day, s.dailyHour, s.dailyMinute);
      if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        _dailyId,
        'Agenda hari ini',
        'Cek tugas, ujian, dan jadwal kuliahmu hari ini.',
        next,
        _details,
        androidScheduleMode: await _mode(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Gagal menjadwalkan pengingat harian: $e');
    }
  }

  /// Menjadwalkan ulang semuanya (dipanggil setelah pengaturan berubah).
  static Future<void> rescheduleAll({
    required Iterable<Task> tasks,
    required Iterable<Course> courses,
  }) async {
    if (!_ready) return;
    await cancelAll();
    if (!settings.enabled) return;
    for (final t in tasks) {
      await scheduleTask(t);
    }
    for (final c in courses) {
      await scheduleCourse(c);
    }
    await scheduleDaily();
  }

  /// Notifikasi percobaan langsung, untuk memastikan notifikasi berfungsi.
  static Future<bool> showTest() async {
    if (!_ready) return false;
    try {
      await _plugin.show(
        _testId,
        'Notifikasi TugasKu aktif',
        'Pengingat tugas dan jadwal kuliah akan muncul seperti ini.',
        _details,
      );
      return true;
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi uji: $e');
      return false;
    }
  }
}
