import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku/data/models/notification_settings.dart';

void main() {
  test('Label waktu pengingat mudah dibaca', () {
    expect(NotificationSettings.leadLabel(0), 'Tepat waktu');
    expect(NotificationSettings.leadLabel(15), '15 menit sebelum');
    expect(NotificationSettings.leadLabel(60), '1 jam sebelum');
    expect(NotificationSettings.leadLabel(1440), '1 hari sebelum');
    expect(NotificationSettings.leadLabel(10080), '1 minggu sebelum');
  });

  test('Pengaturan notifikasi bawaan aktif', () {
    const s = NotificationSettings();
    expect(s.enabled, isTrue);
    expect(s.taskLeadMinutes, 1440);
    expect(s.courseLeadMinutes, 15);
    expect(s.dailyEnabled, isFalse);
    expect(s.copyWith(enabled: false).enabled, isFalse);
    expect(s.dailyTime, '07:00');
  });
}
