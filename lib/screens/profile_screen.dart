import 'package:flutter/material.dart';

import '../models.dart';
import '../nav.dart';
import '../store.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets.dart';

class _Achievement {
  final String title;
  final String desc;
  final IconData icon;
  final bool unlocked;
  const _Achievement(this.title, this.desc, this.icon, this.unlocked);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool weekly = false; // false = 7 days, true = 8 weeks

  List<_Achievement> _achievements(AppStore s) => [
        _Achievement('First steps', 'Complete your first run',
            Icons.flag_rounded, s.totalRuns >= 1),
        _Achievement('5K club', 'Run 5 km in one go',
            Icons.looks_5_rounded, s.longestRunKm >= 5),
        _Achievement('10K club', 'Run 10 km in one go',
            Icons.emoji_events_rounded, s.longestRunKm >= 10),
        _Achievement('Half marathon', 'Run 21.1 km in one go',
            Icons.military_tech_rounded, s.longestRunKm >= 21.1),
        _Achievement('50 km total', 'Reach 50 km in total',
            Icons.route_rounded, s.totalKm >= 50),
        _Achievement('100 km total', 'Reach 100 km in total',
            Icons.terrain_rounded, s.totalKm >= 100),
        _Achievement('7-day streak', 'Be active 7 days in a row',
            Icons.local_fire_department_rounded, s.longestStreak >= 7),
        _Achievement('Strength starter', 'Finish 5 workouts',
            Icons.fitness_center_rounded, s.workouts.length >= 5),
      ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.I,
      builder: (context, _) {
        final s = AppStore.I;
        final achievements = _achievements(s);
        final unlocked = achievements.where((a) => a.unlocked).length;

        final values = weekly ? s.kmLastWeeks(8) : s.kmLast7Days();
        final labels = weekly ? s.lastWeeksLabels(8) : s.last7Labels();

        final items = <_Activity>[
          for (final r in s.runs) _Activity(r.date, run: r),
          for (final w in s.workouts) _Activity(w.date, workout: w),
        ]..sort((a, b) => b.date.compareTo(a.date));

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                // header
                Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: C.accent,
                      child: Text(
                        s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w900,
                          fontSize: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 24, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                            'Weekly goal · ${s.weeklyGoalKm.toStringAsFixed(0)} km',
                            style: const TextStyle(color: C.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _editProfile(context),
                      style: IconButton.styleFrom(backgroundColor: C.surface2),
                      icon: const Icon(Icons.edit_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // stats grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.9,
                  children: [
                    _tile('TOTAL DISTANCE', s.totalKm.toStringAsFixed(1), 'km'),
                    _tile('RUNS', '${s.totalRuns}', ''),
                    _tile('TIME RUNNING', fmtHours(s.totalSeconds), ''),
                    _tile('BEST PACE', fmtPace(s.bestPace), '/km'),
                    _tile('LONGEST RUN', s.longestRunKm.toStringAsFixed(1), 'km'),
                    _tile('BEST STREAK', '${s.longestStreak}', 'days'),
                  ],
                ),

                SectionHeader(
                  'Distance',
                  trailing: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      selectedBackgroundColor: C.accent,
                      selectedForegroundColor: Colors.black,
                    ),
                    segments: const [
                      ButtonSegment(value: false, label: Text('7D')),
                      ButtonSegment(value: true, label: Text('8W')),
                    ],
                    selected: {weekly},
                    onSelectionChanged: (v) => setState(() => weekly = v.first),
                  ),
                ),
                AppCard(child: BarChart(values: values, labels: labels, height: 160)),

                SectionHeader(
                  'Achievements',
                  trailing: Text('$unlocked / ${achievements.length}',
                      style: const TextStyle(
                          color: C.accent, fontWeight: FontWeight.w800)),
                ),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [for (final a in achievements) _badge(a)],
                ),

                const SectionHeader('Recent activity'),
                if (items.isEmpty)
                  AppCard(
                    child: Column(
                      children: [
                        const Text(
                          'No activity yet. Your runs and workouts will show up here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: C.muted, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          style: primaryButton(height: 48),
                          onPressed: () => Nav.tab.value = 2,
                          child: const Text('Start your first run'),
                        ),
                      ],
                    ),
                  )
                else
                  for (final a in items.take(15)) ...[
                    _activityTile(context, a),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tile(String label, String value, String unit) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: StatBlock(label: label, value: value, unit: unit),
      ),
    );
  }

  Widget _badge(_Achievement a) {
    final c = a.unlocked ? C.accent : C.muted;
    return AppCard(
      color: a.unlocked ? C.surface : C.surface.withOpacity(0.6),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(a.unlocked ? a.icon : Icons.lock_outline_rounded,
              color: c, size: 28),
          const Spacer(),
          Text(a.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: a.unlocked ? Colors.white : C.muted)),
          const SizedBox(height: 2),
          Text(a.desc,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: C.muted, fontSize: 12, height: 1.3)),
        ],
      ),
    );
  }

  Widget _activityTile(BuildContext context, _Activity a) {
    if (a.run != null) {
      final r = a.run!;
      return AppCard(
        padding: const EdgeInsets.all(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RunDetailScreen(run: r)),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: C.accent.withOpacity(0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.directions_run_rounded, color: C.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${r.distanceKm.toStringAsFixed(2)} km run',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    '${fmtDate(r.date)} · ${fmtDuration(r.durationSec)} · ${fmtPace(r.paceSecPerKm)} /km',
                    style: const TextStyle(color: C.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: C.muted),
          ],
        ),
      );
    }
    final w = a.workout!;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: C.purple.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.fitness_center_rounded, color: C.purple),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${fmtDate(w.date)} · ${w.minutes} min · ${w.calories} kcal',
                    style: const TextStyle(color: C.muted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final s = AppStore.I;
    final ctrl = TextEditingController(text: s.name);
    var goal = s.weeklyGoalKm.clamp(5.0, 100.0).toDouble();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: C.surface,
          title: const Text('Edit profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Your name'),
              ),
              const SizedBox(height: 22),
              Text('Weekly goal: ${goal.toStringAsFixed(0)} km'),
              Slider(
                value: goal,
                min: 5,
                max: 100,
                divisions: 19,
                activeColor: C.accent,
                onChanged: (v) => setLocal(() => goal = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: C.accent,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                final n = ctrl.text.trim();
                s.setProfile(n.isEmpty ? 'Runner' : n, goal);
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }
}

class _Activity {
  final DateTime date;
  final RunRecord? run;
  final WorkoutLog? workout;
  const _Activity(this.date, {this.run, this.workout});
}

// ───────────────────────── Run detail ─────────────────────────

class RunDetailScreen extends StatelessWidget {
  final RunRecord run;
  const RunDetailScreen({super.key, required this.run});

  @override
  Widget build(BuildContext context) {
    final r = run;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Run details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Text(fmtDateTime(r.date),
              style: const TextStyle(color: C.muted)),
          const SizedBox(height: 4),
          Text('${r.distanceKm.toStringAsFixed(2)} km',
              style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          RouteView(points: r.route, height: 260, emptyText: 'No route recorded'),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                        child: StatBlock(
                            label: 'TIME', value: fmtDuration(r.durationSec))),
                    Expanded(
                        child: StatBlock(
                            label: 'AVG PACE',
                            value: fmtPace(r.paceSecPerKm),
                            unit: '/km')),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                        child: StatBlock(
                            label: 'CALORIES',
                            value: '${r.calories}',
                            unit: 'kcal')),
                    Expanded(
                        child: StatBlock(
                            label: 'AVG SPEED',
                            value: r.durationSec > 0
                                ? (r.distanceKm / (r.durationSec / 3600))
                                    .toStringAsFixed(1)
                                : '0.0',
                            unit: 'km/h')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: const Text('Delete this run?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: C.warn),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      AppStore.I.deleteRun(run.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}
