import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/course.dart';
import '../../providers/auth_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/task_provider.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/task_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Widget _step(int i, Widget child) => Reveal(
        animation: _intro,
        start: (0.05 + i * 0.12).clamp(0.0, 0.7),
        end: (0.55 + i * 0.12).clamp(0.4, 1.0),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tasks = context.watch<TaskProvider>();
    final schedule = context.watch<ScheduleProvider>();

    final today = tasks.todayTasks;
    final done = today.where((t) => t.done).length;
    final upcoming = tasks.upcoming(3);
    final todayCourses = schedule.today;
    final firstName = (auth.user?.name ?? '').trim().split(' ').first;
    final greeting = firstName.isEmpty ? 'Halo!' : 'Halo, $firstName!';
    final dateLabel = DateFormat('EEEE, d MMMM', 'id_ID').format(DateTime.now());
    final summary = today.isEmpty
        ? 'Tidak ada tenggat hari ini'
        : '${today.length} tugas hari ini';
    final topInset = MediaQuery.paddingOf(context).top;
    const headerHeight = 178.0;

    return Scaffold(
      floatingActionButton: GradientFab(
        label: 'Tugas Baru',
        tooltip: 'Tambah tugas baru',
        onPressed: () => context.push('/tasks/form'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Stack(
            children: [
              WavePageHeader(
                eyebrow: AppConstants.appName,
                title: greeting,
                subtitle: '$dateLabel · $summary',
                height: headerHeight,
                actions: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: IconButton(
                      tooltip: 'Pengaturan pengingat',
                      icon: const Icon(Icons.notifications_outlined, size: 22),
                      onPressed: () => context.push('/settings/notifications'),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, topInset + 114, 16, 0),
                child: _step(0, _ProgressCard(done: done, total: today.length)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _step(
                  1,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SectionTitle(
                        'Deadline Terdekat',
                        actionLabel: 'Lihat semua',
                        onAction: () => context.go('/tasks'),
                      ),
                      if (upcoming.isEmpty)
                        const _EmptyHint('Belum ada tugas. Tekan + untuk menambah.')
                      else
                        for (final t in upcoming)
                          TaskCard(
                            task: t,
                            onTap: () => context.push('/tasks/form?id=${t.id}'),
                            onToggle: (_) => tasks.toggleDone(t),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _step(
                  2,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SectionTitle(
                        'Kuliah Hari Ini',
                        trailingText: todayCourses.isEmpty
                            ? null
                            : '${todayCourses.length} mata kuliah',
                      ),
                      if (todayCourses.isEmpty)
                        const _EmptyHint('Tidak ada kuliah hari ini.')
                      else
                        for (final c in todayCourses) _CourseTile(course: c),
                    ],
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

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final progress = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final pct = (progress * 100).round();

    return Container(
      decoration: softCardDecoration(context, radius: 18),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progres Hari Ini',
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : AppTheme.primary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      total == 0
                          ? 'Tidak ada tenggat hari ini'
                          : '$done dari $total tugas selesai',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: AppTheme.gradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$pct%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) => Container(
              height: 9,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  width: constraints.maxWidth * progress,
                  height: 9,
                  decoration: BoxDecoration(
                    gradient: AppTheme.gradient,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(
    this.text, {
    this.actionLabel,
    this.onAction,
    this.trailingText,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? trailingText;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (actionLabel != null && onAction != null)
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              )
            else if (trailingText != null)
              Text(
                trailingText!,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).hintColor,
                ),
              ),
          ],
        ),
      );
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: softCardDecoration(context),
        child: Text(
          text,
          style: TextStyle(color: Theme.of(context).hintColor),
        ),
      );
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: softCardDecoration(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/schedule/form?id=${course.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.primary.withValues(alpha: 0.25)
                        : const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.menu_book_outlined,
                    color: isDark ? const Color(0xFF93C5FD) : AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${course.start} – ${course.end}${course.room.isEmpty ? '' : ' · ${course.room}'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.hintColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
