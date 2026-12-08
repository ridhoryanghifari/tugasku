import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/date_helper.dart';
import '../../core/utils/validators.dart';
import '../../data/models/course.dart';
import '../../data/models/notification_settings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/dashboard_widgets.dart';

/// Form tambah / ubah mata kuliah (input manual).
class CourseFormScreen extends StatefulWidget {
  const CourseFormScreen({super.key, this.id});
  final int? id;

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _room = TextEditingController();
  final _lecturer = TextEditingController();
  Course? _editing;
  int _day = DateTime.now().weekday;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 10, minute: 0);
  bool _reminder = true;

  @override
  void initState() {
    super.initState();
    final id = widget.id;
    if (id != null) _editing = context.read<ScheduleProvider>().byId(id);
    final c = _editing;
    if (c != null) {
      _name.text = c.name;
      _room.text = c.room;
      _lecturer.text = c.lecturer;
      _day = c.day;
      _start = DateHelper.strToTime(c.start);
      _end = DateHelper.strToTime(c.end);
      _reminder = c.reminder;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    _lecturer.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isStart) async {
    final t = await showTimePicker(
        context: context, initialTime: isStart ? _start : _end);
    if (t == null) return;
    setState(() => isStart ? _start = t : _end = t);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (DateHelper.toMinutes(_end) <= DateHelper.toMinutes(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jam selesai harus setelah jam mulai')));
      return;
    }
    final provider = context.read<ScheduleProvider>();
    final course = Course(
      id: _editing?.id,
      userId: context.read<AuthProvider>().user!.id,
      name: _name.text.trim(),
      day: _day,
      start: DateHelper.timeToStr(_start),
      end: DateHelper.timeToStr(_end),
      room: _room.text.trim(),
      lecturer: _lecturer.text.trim(),
      reminder: _reminder,
    );

    // Peringatkan bila jamnya bentrok dengan mata kuliah lain di hari yang sama.
    final clash = provider.conflictsWith(course);
    if (clash.isNotEmpty) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Jadwal bentrok'),
          content: Text('Bertabrakan dengan:\n'
              '${clash.map((c) => '• ${c.name} (${c.start}–${c.end})').join('\n')}\n\n'
              'Tetap simpan?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Periksa lagi')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Tetap simpan')),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }

    if (_editing == null) {
      await provider.add(course);
    } else {
      await provider.update(course);
    }
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus mata kuliah?'),
        content: Text('"${_editing!.name}" akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<ScheduleProvider>().delete(_editing!.id!);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final notif = context.watch<SettingsProvider>().notif;
    return Scaffold(
      body: Column(
        children: [
          WavePageHeader(
            title: _editing == null ? 'Tambah Mata Kuliah' : 'Ubah Mata Kuliah',
            subtitle: 'Atur hari, jam, dan pengingat kuliah',
            onBack: () => context.pop(),
            actions: [
              if (_editing != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Hapus mata kuliah',
                  onPressed: _delete,
                ),
            ],
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    const FieldLabel('Nama Mata Kuliah'),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                          hintText: 'Contoh: Pemrograman Mobile'),
                      validator: (v) => Validators.required(v, 'Nama mata kuliah'),
                    ),
                    const FieldLabel('Hari'),
                    DropdownButtonFormField<int>(
                      initialValue: _day,
                      items: [
                        for (var d = 1; d <= 7; d++)
                          DropdownMenuItem(value: d, child: Text(DateHelper.dayName(d))),
                      ],
                      onChanged: (v) => setState(() => _day = v ?? _day),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel('Jam Mulai'),
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _pick(true),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                      suffixIcon: Icon(Icons.access_time)),
                                  child: Text(DateHelper.timeToStr(_start)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel('Jam Selesai'),
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _pick(false),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                      suffixIcon: Icon(Icons.access_time)),
                                  child: Text(DateHelper.timeToStr(_end)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const FieldLabel('Ruang'),
                    TextFormField(
                      controller: _room,
                      decoration: const InputDecoration(hintText: 'Contoh: Lab 2'),
                    ),
                    const FieldLabel('Dosen'),
                    TextFormField(
                      controller: _lecturer,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(hintText: 'Nama dosen (opsional)'),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: softCardDecoration(context),
                      child: SwitchListTile(
                        title: const Text('Pengingat',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(!notif.enabled || !notif.courseEnabled
                            ? 'Notifikasi jadwal kuliah sedang mati di pengaturan Profil'
                            : (notif.courseLeadMinutes == 0
                                ? 'Tepat saat kuliah dimulai (setiap minggu)'
                                : '${NotificationSettings.leadLabel(notif.courseLeadMinutes)} kuliah dimulai (setiap minggu)')),
                        value: _reminder,
                        onChanged: (v) => setState(() => _reminder = v),
                      ),
                    ),
                    const SizedBox(height: 22),
                    AppButton(label: 'Simpan Mata Kuliah', onPressed: _save),
                    if (_editing != null) ...[
                      const SizedBox(height: 10),
                      AppButton(
                          label: 'Hapus Mata Kuliah',
                          outlined: true,
                          onPressed: _delete),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
