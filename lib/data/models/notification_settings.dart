import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan notifikasi yang bisa diatur pengguna (disimpan di perangkat).
class NotificationSettings {
  const NotificationSettings({
    this.enabled = true,
    this.taskEnabled = true,
    this.taskLeadMinutes = 1440,
    this.courseEnabled = true,
    this.courseLeadMinutes = 15,
    this.dailyEnabled = false,
    this.dailyHour = 7,
    this.dailyMinute = 0,
  });

  /// Saklar utama: bila mati, tidak ada notifikasi apa pun.
  final bool enabled;

  final bool taskEnabled;
  final int taskLeadMinutes;

  final bool courseEnabled;
  final int courseLeadMinutes;

  /// Pengingat harian: "cek agenda hari ini" pada jam yang dipilih.
  final bool dailyEnabled;
  final int dailyHour;
  final int dailyMinute;

  static const taskLeadOptions = [0, 30, 60, 180, 360, 720, 1440, 2880, 4320, 10080];
  static const courseLeadOptions = [0, 5, 10, 15, 30, 45, 60];

  NotificationSettings copyWith({
    bool? enabled,
    bool? taskEnabled,
    int? taskLeadMinutes,
    bool? courseEnabled,
    int? courseLeadMinutes,
    bool? dailyEnabled,
    int? dailyHour,
    int? dailyMinute,
  }) =>
      NotificationSettings(
        enabled: enabled ?? this.enabled,
        taskEnabled: taskEnabled ?? this.taskEnabled,
        taskLeadMinutes: taskLeadMinutes ?? this.taskLeadMinutes,
        courseEnabled: courseEnabled ?? this.courseEnabled,
        courseLeadMinutes: courseLeadMinutes ?? this.courseLeadMinutes,
        dailyEnabled: dailyEnabled ?? this.dailyEnabled,
        dailyHour: dailyHour ?? this.dailyHour,
        dailyMinute: dailyMinute ?? this.dailyMinute,
      );

  static const _k = 'notif_';

  static Future<NotificationSettings> load() async {
    final p = await SharedPreferences.getInstance();
    const d = NotificationSettings();
    return NotificationSettings(
      enabled: p.getBool('${_k}enabled') ?? d.enabled,
      taskEnabled: p.getBool('${_k}task') ?? d.taskEnabled,
      taskLeadMinutes: p.getInt('${_k}task_lead') ?? d.taskLeadMinutes,
      courseEnabled: p.getBool('${_k}course') ?? d.courseEnabled,
      courseLeadMinutes: p.getInt('${_k}course_lead') ?? d.courseLeadMinutes,
      dailyEnabled: p.getBool('${_k}daily') ?? d.dailyEnabled,
      dailyHour: p.getInt('${_k}daily_h') ?? d.dailyHour,
      dailyMinute: p.getInt('${_k}daily_m') ?? d.dailyMinute,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('${_k}enabled', enabled);
    await p.setBool('${_k}task', taskEnabled);
    await p.setInt('${_k}task_lead', taskLeadMinutes);
    await p.setBool('${_k}course', courseEnabled);
    await p.setInt('${_k}course_lead', courseLeadMinutes);
    await p.setBool('${_k}daily', dailyEnabled);
    await p.setInt('${_k}daily_h', dailyHour);
    await p.setInt('${_k}daily_m', dailyMinute);
  }

  String get dailyTime =>
      '${dailyHour.toString().padLeft(2, '0')}:${dailyMinute.toString().padLeft(2, '0')}';

  /// "Tepat waktu", "15 menit sebelum", "1 hari sebelum", dst.
  static String leadLabel(int minutes) {
    if (minutes <= 0) return 'Tepat waktu';
    if (minutes % 10080 == 0) return '${minutes ~/ 10080} minggu sebelum';
    if (minutes % 1440 == 0) return '${minutes ~/ 1440} hari sebelum';
    if (minutes % 60 == 0) return '${minutes ~/ 60} jam sebelum';
    return '$minutes menit sebelum';
  }
}
