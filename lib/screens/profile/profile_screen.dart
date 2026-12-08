import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/task_provider.dart';
import '../../services/notification_service.dart';
import '../widgets/dashboard_widgets.dart';
import 'notification_settings_screen.dart' show applyNotificationSettings;

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      // Setelah logout, redirect GoRouter otomatis ke /login.
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final tasks = context.watch<TaskProvider>();
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    final week = tasks.doneThisWeek();
    final maxY = (week.reduce((a, b) => a > b ? a : b) + 2).toDouble();
    final today = DateTime.now().weekday - 1;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          WavePageHeader(
            title: 'Statistik & Profil',
            subtitle: user?.name ?? '',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: softCardDecoration(context),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          gradient: AppTheme.gradient,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          (user?.name.isNotEmpty ?? false)
                              ? user!.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.name ?? '',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            Text(user?.email ?? '',
                                style: TextStyle(color: theme.hintColor, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _StatBox(value: '${tasks.doneCount}', label: 'Selesai'),
                    const SizedBox(width: 10),
                    _StatBox(value: '${tasks.activeCount}', label: 'Aktif'),
                    const SizedBox(width: 10),
                    _StatBox(value: '${tasks.upcomingExams}', label: 'Ujian'),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Tugas Selesai Minggu Ini',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  decoration: softCardDecoration(context),
                  child: SizedBox(
                    height: 190,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: maxY,
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (v, meta) => Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(DateHelper.daysShort[v.toInt()],
                                      style: const TextStyle(fontSize: 11)),
                                ),
                              ),
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < 7; i++)
                              BarChartGroupData(x: i, barRods: [
                                BarChartRodData(
                                  toY: week[i].toDouble(),
                                  width: 18,
                                  borderRadius: BorderRadius.circular(4),
                                  color: i == today
                                      ? AppTheme.primary
                                      : AppTheme.primary.withValues(alpha: 0.35),
                                ),
                              ]),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: softCardDecoration(context),
                  child: SwitchListTile(
                    secondary: Icon(
                        settings.notif.enabled
                            ? Icons.notifications_active
                            : Icons.notifications_off_outlined,
                        color: settings.notif.enabled ? AppTheme.primary : null),
                    title: const Text('Notifikasi'),
                    subtitle: Text(settings.notif.enabled ? 'Aktif' : 'Dimatikan'),
                    value: settings.notif.enabled,
                    onChanged: (v) async {
                      final messenger = ScaffoldMessenger.of(context);
                      await applyNotificationSettings(
                          context, settings.notif.copyWith(enabled: v));
                      if (!v) return;
                      final ok = await NotificationService.requestPermission();
                      if (!ok) {
                        messenger.showSnackBar(const SnackBar(
                            content: Text(
                                'Izin notifikasi ditolak. Aktifkan di pengaturan perangkat.')));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: softCardDecoration(context),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    leading: const Icon(Icons.tune),
                    title: const Text('Atur waktu pengingat'),
                    subtitle:
                        const Text('Kapan notifikasi tugas, kuliah, dan harian muncul'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings/notifications'),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: softCardDecoration(context),
                  child: SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Mode Gelap'),
                    value: settings.isDark(context),
                    onChanged: settings.setDark,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: softCardDecoration(context),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: const Text('Keluar', style: TextStyle(color: Colors.red)),
                    onTap: () => _logout(context),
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

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primary)),
              Text(label, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
            ],
          ),
        ),
      );
}
