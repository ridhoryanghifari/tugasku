import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/notification_settings.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/task_provider.dart';
import '../../services/notification_service.dart';
import '../widgets/dashboard_widgets.dart';

/// Menyimpan pengaturan notifikasi lalu menjadwalkan ulang semua pengingat.
Future<void> applyNotificationSettings(
    BuildContext context, NotificationSettings s) async {
  final settings = context.read<SettingsProvider>();
  final tasks = context.read<TaskProvider>();
  final schedule = context.read<ScheduleProvider>();
  await settings.setNotif(s);
  await NotificationService.rescheduleAll(
    tasks: tasks.tasks,
    courses: schedule.courses,
  );
}

/// Saklar utama + waktu pengingat yang bisa diatur pengguna.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  int _pending = 0;
  bool _allowed = true;
  bool _exactOk = true;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    final pending = await NotificationService.pendingCount();
    final allowed = await NotificationService.isAllowed();
    final exact = await NotificationService.canScheduleExact();
    if (!mounted) return;
    setState(() {
      _pending = pending;
      _allowed = allowed;
      _exactOk = exact;
    });
  }

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _update(NotificationSettings s) async {
    await applyNotificationSettings(context, s);
    await _refreshStatus();
  }

  Future<void> _setMaster(NotificationSettings cur, bool on) async {
    await _update(cur.copyWith(enabled: on));
    if (!on || !mounted) return;
    final ok = await NotificationService.requestPermission();
    if (!mounted) return;
    if (!ok) _msg('Izin notifikasi ditolak. Aktifkan di pengaturan perangkat.');
    await _refreshStatus();
  }

  Future<int?> _pickLead(String title, List<int> options, int current) {
    final items = {...options, current}.toList()..sort();
    return showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (final m in items)
            ListTile(
              title: Text(NotificationSettings.leadLabel(m)),
              trailing: m == current
                  ? const Icon(Icons.check, color: AppTheme.primary)
                  : null,
              onTap: () => Navigator.pop(ctx, m),
            ),
        ],
      ),
    );
  }

  Future<void> _pickDailyTime(NotificationSettings cur) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur.dailyHour, minute: cur.dailyMinute),
      helpText: 'Jam pengingat harian',
    );
    if (t == null || !mounted) return;
    await _update(cur.copyWith(dailyHour: t.hour, dailyMinute: t.minute));
  }

  Future<void> _sendTest() async {
    final ok = await NotificationService.showTest();
    if (!mounted) return;
    _msg(ok
        ? 'Notifikasi uji dikirim. Jika tidak muncul, periksa izin notifikasi perangkat.'
        : 'Notifikasi tidak tersedia di perangkat/platform ini.');
  }

  Widget _section(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.bold, color: AppTheme.primary)),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().notif;
    final theme = Theme.of(context);
    final on = s.enabled;

    return Scaffold(
      body: Column(
        children: [
          WavePageHeader(
            title: 'Pengaturan Notifikasi',
            subtitle: 'Waktu pengingat tugas, kuliah, dan harian',
            onBack: () => context.pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (!NotificationService.isReady)
                  Card(
                    color: const Color(0xFFFEF3C7),
                    elevation: 0,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Notifikasi tidak tersedia di platform ini (hanya Android/iOS). '
                        'Pengaturan tetap tersimpan.',
                        style: TextStyle(color: Color(0xFF92400E)),
                      ),
                    ),
                  ),
                Container(
                  decoration: softCardDecoration(context),
                  child: SwitchListTile(
                    secondary: Icon(
                        on ? Icons.notifications_active : Icons.notifications_off,
                        color: on ? AppTheme.primary : theme.hintColor),
                    title: const Text('Aktifkan notifikasi',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(on
                        ? 'Semua pengingat aktif sesuai pengaturan di bawah'
                        : 'Semua pengingat dimatikan'),
                    value: on,
                    onChanged: (v) => _setMaster(s, v),
                  ),
                ),

                _section(context, 'TUGAS, KUIS & UJIAN'),
                Container(
                  decoration: softCardDecoration(context),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Ingatkan tenggat'),
                        subtitle:
                            const Text('Berlaku untuk agenda yang pengingatnya menyala'),
                        value: s.taskEnabled,
                        onChanged: on ? (v) => _update(s.copyWith(taskEnabled: v)) : null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        enabled: on && s.taskEnabled,
                        title: const Text('Waktu pengingat'),
                        subtitle: Text(NotificationSettings.leadLabel(s.taskLeadMinutes)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: on && s.taskEnabled
                            ? () async {
                                final m = await _pickLead('Ingatkan tugas',
                                    NotificationSettings.taskLeadOptions, s.taskLeadMinutes);
                                if (m != null) {
                                  await _update(s.copyWith(taskLeadMinutes: m));
                                }
                              }
                            : null,
                      ),
                    ],
                  ),
                ),

                _section(context, 'JADWAL KULIAH'),
                Container(
                  decoration: softCardDecoration(context),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Ingatkan jadwal kuliah'),
                        subtitle: const Text('Setiap minggu, pada hari kuliah'),
                        value: s.courseEnabled,
                        onChanged:
                            on ? (v) => _update(s.copyWith(courseEnabled: v)) : null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        enabled: on && s.courseEnabled,
                        title: const Text('Waktu pengingat'),
                        subtitle:
                            Text(NotificationSettings.leadLabel(s.courseLeadMinutes)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: on && s.courseEnabled
                            ? () async {
                                final m = await _pickLead(
                                    'Ingatkan kuliah',
                                    NotificationSettings.courseLeadOptions,
                                    s.courseLeadMinutes);
                                if (m != null) {
                                  await _update(s.copyWith(courseLeadMinutes: m));
                                }
                              }
                            : null,
                      ),
                    ],
                  ),
                ),

                _section(context, 'PENGINGAT HARIAN'),
                Container(
                  decoration: softCardDecoration(context),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Ringkasan agenda harian'),
                        subtitle: const Text('Pengingat tiap hari untuk mengecek agenda'),
                        value: s.dailyEnabled,
                        onChanged:
                            on ? (v) => _update(s.copyWith(dailyEnabled: v)) : null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        enabled: on && s.dailyEnabled,
                        title: const Text('Jam'),
                        subtitle: Text(s.dailyTime),
                        trailing: const Icon(Icons.access_time),
                        onTap: on && s.dailyEnabled ? () => _pickDailyTime(s) : null,
                      ),
                    ],
                  ),
                ),

                _section(context, 'STATUS'),
                Container(
                  decoration: softCardDecoration(context),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StatusRow(
                          ok: _allowed,
                          text: _allowed
                              ? 'Izin notifikasi perangkat: diizinkan'
                              : 'Izin notifikasi perangkat: ditolak',
                        ),
                        const SizedBox(height: 6),
                        _StatusRow(ok: true, text: '$_pending pengingat terjadwal'),
                        if (!_exactOk) ...[
                          const SizedBox(height: 6),
                          const _StatusRow(
                              ok: false,
                              text: 'Alarm tepat waktu belum diizinkan; '
                                  'pengingat bisa terlambat beberapa menit'),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _sendTest,
                              icon: const Icon(Icons.notification_add_outlined, size: 18),
                              label: const Text('Kirim notifikasi uji'),
                            ),
                            if (!_allowed)
                              OutlinedButton(
                                onPressed: () async {
                                  await NotificationService.requestPermission();
                                  await _refreshStatus();
                                },
                                child: const Text('Minta izin'),
                              ),
                            if (!_exactOk)
                              OutlinedButton(
                                onPressed: () async {
                                  await NotificationService.requestExactAlarm();
                                  await _refreshStatus();
                                },
                                child: const Text('Izinkan alarm tepat waktu'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tips: bila notifikasi tidak muncul saat aplikasi ditutup, buka '
                          'pengaturan baterai perangkat dan pilih "Tanpa batasan" untuk TugasKu '
                          '(umum pada Xiaomi, Oppo, Vivo, dan Samsung).',
                          style: TextStyle(color: theme.hintColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.ok, required this.text});
  final bool ok;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ok ? Icons.check_circle : Icons.error_outline,
              size: 18, color: ok ? Colors.green : Colors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      );
}
