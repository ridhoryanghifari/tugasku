import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/course.dart';
import '../../data/models/notification_settings.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/dashboard_widgets.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int _day = DateTime.now().weekday; // 1 = Senin ... 7 = Minggu

  Future<bool> _confirmDelete(Course c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus mata kuliah?'),
        content: Text('"${c.name}" (${DateHelper.dayName(c.day)}, ${c.start}) akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _delete(Course c) async {
    if (!await _confirmDelete(c) || !mounted) return;
    await context.read<ScheduleProvider>().delete(c.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('"${c.name}" dihapus')));
  }

  Future<void> _deleteAll() async {
    final provider = context.read<ScheduleProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus semua jadwal?'),
        content: Text('${provider.courses.length} mata kuliah akan dihapus. '
            'Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus semua', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await provider.deleteAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Semua jadwal dihapus')));
  }

  Future<void> _toggleReminder(Course c) async {
    final globalOn = context.read<SettingsProvider>().notif.enabled;
    final messenger = ScaffoldMessenger.of(context);
    await context.read<ScheduleProvider>().toggleReminder(c);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(!c.reminder
          ? (globalOn
              ? 'Pengingat "${c.name}" dinyalakan'
              : 'Pengingat dinyalakan, tetapi notifikasi global sedang mati (Profil)')
          : 'Pengingat "${c.name}" dimatikan'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ScheduleProvider>();
    final notif = context.watch<SettingsProvider>().notif;
    // Pindah ke hari mata kuliah yang baru ditambah / diubah.
    final focus = provider.takeFocusDay();
    if (focus != null) _day = focus;

    final list = provider.coursesOn(_day);
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          WavePageHeader(
            title: 'Jadwal Kuliah',
            subtitle: '${provider.courses.length} mata kuliah tersimpan',
            actions: [
              IconButton(
                onPressed: () => context.push('/schedule/import'),
                tooltip: 'Impor jadwal dari foto',
                icon: const Icon(Icons.document_scanner_outlined),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Tambah mata kuliah',
                onPressed: () => context.push('/schedule/form'),
              ),
              PopupMenuButton<String>(
                tooltip: 'Menu',
                onSelected: (v) {
                  if (v == 'delete_all') _deleteAll();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete_all',
                    enabled: provider.courses.isNotEmpty,
                    child: const Text('Hapus semua jadwal'),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(
            height: 76,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              itemCount: 7,
              itemBuilder: (context, i) {
                final d = i + 1;
                final selected = d == _day;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppTheme.primary,
                    label: SizedBox(
                      width: 44,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(DateHelper.daysShort[i],
                              style: TextStyle(
                                  color: selected ? Colors.white : null,
                                  fontWeight: FontWeight.bold)),
                          Text('${provider.coursesOn(d).length} kuliah',
                              style: TextStyle(
                                  fontSize: 10, color: selected ? Colors.white70 : null)),
                        ],
                      ),
                    ),
                    onSelected: (_) => setState(() => _day = d),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_available, size: 56, color: theme.hintColor),
                        const SizedBox(height: 8),
                        Text('Tidak ada kuliah hari ${DateHelper.dayName(_day)}',
                            style: TextStyle(color: theme.hintColor)),
                        const SizedBox(height: 4),
                        Text('Tambah manual (+) atau impor dari foto',
                            style: TextStyle(color: theme.hintColor, fontSize: 12)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final c = list[i];
                      return Dismissible(
                        key: ValueKey('course-${c.id}'),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) => _confirmDelete(c),
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.only(right: 20),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => provider.delete(c.id!),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: 50,
                                child: Text(c.start,
                                    style: const TextStyle(
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.bold)),
                              ),
                              Column(
                                children: [
                                  const CircleAvatar(
                                      radius: 5, backgroundColor: AppTheme.primary),
                                  Expanded(
                                      child: Container(width: 2, color: theme.dividerColor)),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: softCardDecoration(context),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => context.push('/schedule/form?id=${c.id}'),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(c.name,
                                                    style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 15)),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${c.start} – ${c.end}'
                                                  '${c.room.isEmpty ? '' : ' · ${c.room}'}'
                                                  '${c.lecturer.isEmpty ? '' : ' · ${c.lecturer}'}',
                                                  style: TextStyle(
                                                      color: theme.hintColor, fontSize: 12),
                                                ),
                                                if (c.reminder && notif.enabled && notif.courseEnabled)
                                                  Padding(
                                                    padding: const EdgeInsets.only(top: 6),
                                                    child: Text(
                                                        'Pengingat ${NotificationSettings.leadLabel(notif.courseLeadMinutes).toLowerCase()}',
                                                        style: const TextStyle(
                                                            fontSize: 11,
                                                            color: AppTheme.primary)),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: c.reminder
                                                ? 'Matikan pengingat'
                                                : 'Nyalakan pengingat',
                                            visualDensity: VisualDensity.compact,
                                            icon: Icon(
                                              c.reminder
                                                  ? Icons.notifications_active
                                                  : Icons.notifications_off_outlined,
                                              size: 22,
                                              color: c.reminder
                                                  ? AppTheme.primary
                                                  : theme.hintColor,
                                            ),
                                            onPressed: () => _toggleReminder(c),
                                          ),
                                          PopupMenuButton<String>(
                                            tooltip: 'Menu',
                                            padding: EdgeInsets.zero,
                                            onSelected: (v) {
                                              if (v == 'edit') {
                                                context.push('/schedule/form?id=${c.id}');
                                              } else if (v == 'delete') {
                                                _delete(c);
                                              }
                                            },
                                            itemBuilder: (_) => const [
                                              PopupMenuItem(value: 'edit', child: Text('Ubah')),
                                              PopupMenuItem(
                                                  value: 'delete',
                                                  child: Text('Hapus',
                                                      style: TextStyle(color: Colors.red))),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
