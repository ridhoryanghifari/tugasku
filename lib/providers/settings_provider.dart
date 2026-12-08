import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/notification_settings.dart';
import '../services/notification_service.dart';

class SettingsProvider extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.system;
  static const _key = 'dark_mode';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getBool(_key);
    if (v != null) {
      themeMode = v ? ThemeMode.dark : ThemeMode.light;
      notifyListeners();
    }
  }

  /// Pengaturan notifikasi (dimuat oleh NotificationService.init saat aplikasi mulai).
  NotificationSettings get notif => NotificationService.settings;

  /// Menyimpan pengaturan. Penjadwalan ulang dilakukan pemanggil
  /// (lihat `applyNotificationSettings`).
  Future<void> setNotif(NotificationSettings s) async {
    NotificationService.settings = s;
    notifyListeners();
    try {
      await s.save();
    } catch (_) {}
  }

  bool isDark(BuildContext context) =>
      themeMode == ThemeMode.dark ||
      (themeMode == ThemeMode.system &&
          MediaQuery.platformBrightnessOf(context) == Brightness.dark);

  Future<void> setDark(bool dark) async {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, dark);
  }
}
