import 'package:flutter/material.dart';

import '../nav.dart';
import '../store.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets.dart';
import 'profile_screen.dart' show RunDetailScreen;

const _tips = [
  'Most of your runs should feel easy. If you cannot chat, slow down.',
  'Drink water through the day, not only during your run.',
  'Sleep is training too. Aim for 7–9 hours when your mileage goes up.',
  'Increase weekly distance by no more than 10% to avoid injury.',
  'A 5-minute dynamic warm-up makes the first kilometre feel better.',
  'Strength training twice a week makes you faster and protects your knees.',
  'Consistency beats intensity. Three easy runs a week add up fast.',
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.I,
      builder: (context, _) {
        final s = AppStore.I;
        final goal = s.weeklyGoalKm;
        final weekKm = s.weekKm;
        final progress = goal > 0 ? weekKm / goal : 0.0;
        final remaining = goal - weekKm;
        final last7 = s.kmLast7Days();
        final last7Total = last7.fold<double>(0, (a, b) => a + b);

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                // header
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_greeting(),
                              style: const TextStyle(color: C.muted, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text(
                            s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 28, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Nav.tab.value = 4,
                      child: CircleAvatar(
                        radius: 23,
                        backgroundColor: C.accent,
                        child: Text(
                          s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w800,
                            fontSize: 19,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // weekly goal
                AppCard(
                  child: Row(
                    children: [
                      Ring(
                        size: 116,
                        progress: progress,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(weekKm.toStringAsFixed(1),
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.w800)),
                            const Text('km',
                                style: TextStyle(color: C.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('WEEKLY GOAL',
                                style: TextStyle(
                                    color: C.muted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8)),
                            const SizedBox(height: 2),
                            Text('${goal.toStringAsFixed(0)} km',
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(
                              remaining <= 0
                                  ? 'Goal smashed! 🎉'
                                  : '${remaining.toStringAsFixed(1)} km to go',
                              style: TextStyle(
                                  color: remaining <= 0 ? C.accent : C.muted),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Pill(
                                  icon: Icons.local_fire_department_rounded,
                                  text: '${s.streak} day streak',
                                  color: C.warn,
                                ),
                                Pill(
                                  icon: Icons.directions_run_rounded,
                                  text: '${s.runsThisWeek} runs',
                                  color: C.accent2,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SectionHeader("Today's session"),
                _todayCard(s),

                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _quick(
                        icon: Icons.play_arrow_rounded,
                        title: 'Start a run',
                        sub: 'GPS tracking',
                        filled: true,
                        onTap: () => Nav.tab.value = 2,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quick(
                        icon: Icons.fitness_center_rounded,
                        title: 'Workout',
                        sub: 'Strength & core',
                        filled: false,
                        onTap: () => Nav.tab.value = 3,
                      ),
                    ),
                  ],
                ),

                SectionHeader(
                  'Last 7 days',
                  trailing: Text(
                    '${last7Total.toStringAsFixed(1)} km',
                    style: const TextStyle(
                        color: C.accent, fontWeight: FontWeight.w800),
                  ),
                ),
                AppCard(
                  child: BarChart(values: last7, labels: s.last7Labels()),
                ),

                if (s.runs.isNotEmpty) ...[
                  const SectionHeader('Latest run'),
                  _lastRun(context, s),
                ],

                const SectionHeader('Coach tip'),
                AppCard(
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded,
                          color: C.accent, size: 26),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _tips[DateTime.now().day % _tips.length],
                          style: const TextStyle(height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _quick({
    required IconData icon,
    required String title,
    required String sub,
    required bool filled,
    required VoidCallback onTap,
  }) {
    final fg = filled ? Colors.black : Colors.white;
    return AppCard(
      color: filled ? C.accent : C.surface,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: filled ? Colors.black : C.accent, size: 30),
          const SizedBox(height: 18),
          Text(title,
              style: TextStyle(
                  color: fg, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(sub,
              style: TextStyle(
                  color: filled ? Colors.black54 : C.muted, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _todayCard(AppStore s) {
    final plan = s.activePlan;
    if (plan == null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('No active plan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'Pick a training plan and we will tell you what to do every day.',
              style: TextStyle(color: C.muted, height: 1.4),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: primaryButton(height: 48),
              onPressed: () => Nav.tab.value = 1,
              child: const Text('Browse plans'),
            ),
          ],
        ),
      );
    }

    final week = s.currentWeek;
    if (week > plan.weeks.length) {
      return AppCard(
        child: Row(
          children: [
            const Text('🏁', style: TextStyle(fontSize: 32)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '${plan.name} complete! Choose a new plan to keep going.',
                style: const TextStyle(height: 1.4),
              ),
            ),
          ],
        ),
      );
    }

    final session = s.todaySession();
    if (session == null) {
      return AppCard(
        child: Row(
          children: [
            const Icon(Icons.hotel_rounded, color: C.accent2, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Rest day · Week $week of ${plan.name}.\nRecovery is part of the plan.',
                style: const TextStyle(height: 1.4),
              ),
            ),
          ],
        ),
      );
    }

    final done = s.isDone(plan.id, week, session.day);
    final color = sessionColor(session.type);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pill(text: session.type, color: color),
              const SizedBox(width: 8),
              Pill(text: 'Week $week · ${plan.name}'),
              const Spacer(),
              if (done)
                const Icon(Icons.check_circle_rounded, color: C.accent),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            session.km > 0
                ? '${session.title} · ${session.km.toStringAsFixed(1)} km'
                : session.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(session.detail,
              style: const TextStyle(color: C.muted, height: 1.4)),
          const SizedBox(height: 14),
          FilledButton(
            style: primaryButton(height: 48),
            onPressed: () => Nav.tab.value = session.km > 0 ? 2 : 3,
            child: Text(session.km > 0 ? 'Start run' : 'Open workouts'),
          ),
        ],
      ),
    );
  }

  Widget _lastRun(BuildContext context, AppStore s) {
    final r = s.runs.first;
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RunDetailScreen(run: r)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            height: 92,
            child: RouteView(points: r.route, height: 92),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fmtDate(r.date),
                    style: const TextStyle(color: C.muted, fontSize: 13)),
                const SizedBox(height: 4),
                Text('${r.distanceKm.toStringAsFixed(2)} km',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '${fmtDuration(r.durationSec)} · ${fmtPace(r.paceSecPerKm)} /km',
                  style: const TextStyle(color: C.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: C.muted),
        ],
      ),
    );
  }
}
