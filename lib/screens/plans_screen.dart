import 'package:flutter/material.dart';

import '../data.dart';
import '../store.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets.dart';

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  Color _levelColor(String level) {
    switch (level) {
      case 'Beginner':
        return C.accent2;
      case 'Intermediate':
        return C.accent;
      default:
        return C.warn;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.I,
      builder: (context, _) {
        final s = AppStore.I;
        final active = s.activePlan;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                const Text('Training plans',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Structured weekly schedules for every goal.',
                    style: TextStyle(color: C.muted)),
                if (active != null) ...[
                  const SectionHeader('Your plan'),
                  _activeCard(context, s, active),
                ],
                const SectionHeader('All plans'),
                for (final p in plans) ...[
                  _planCard(context, p, p.id == s.activePlanId),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _activeCard(BuildContext context, AppStore s, TrainingPlan plan) {
    final done = s.completedSessions(plan);
    final total = plan.totalSessions;
    final week = s.currentWeek;
    final progress = total == 0 ? 0.0 : done / total;
    return AppCard(
      onTap: () => _open(context, plan),
      gradient: LinearGradient(
        colors: [C.accent.withOpacity(0.22), C.surface],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(plan.name,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              Pill(
                text: week > plan.weeks.length
                    ? 'Completed'
                    : 'Week $week / ${plan.weeks.length}',
                color: C.accent,
              ),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: C.surface2,
            color: C.accent,
          ),
          const SizedBox(height: 8),
          Text('$done of $total sessions done',
              style: const TextStyle(color: C.muted, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _planCard(BuildContext context, TrainingPlan p, bool active) {
    return AppCard(
      onTap: () => _open(context, p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pill(text: p.level, color: _levelColor(p.level)),
              const SizedBox(width: 8),
              Pill(text: '${p.weeks.length} weeks'),
              const Spacer(),
              if (active)
                const Icon(Icons.check_circle_rounded, color: C.accent),
            ],
          ),
          const SizedBox(height: 12),
          Text(p.name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(p.tagline, style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.straighten_rounded, size: 16, color: C.muted),
              const SizedBox(width: 6),
              Text('${p.totalKm.toStringAsFixed(0)} km total',
                  style: const TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(width: 16),
              const Icon(Icons.event_available_rounded, size: 16, color: C.muted),
              const SizedBox(width: 6),
              Text('4 sessions / week',
                  style: const TextStyle(color: C.muted, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, TrainingPlan plan) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PlanDetailScreen(plan: plan)),
    );
  }
}

class PlanDetailScreen extends StatefulWidget {
  final TrainingPlan plan;
  const PlanDetailScreen({super.key, required this.plan});

  @override
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  late int selectedWeek;

  @override
  void initState() {
    super.initState();
    final s = AppStore.I;
    if (s.activePlanId == widget.plan.id) {
      selectedWeek = s.currentWeek.clamp(1, widget.plan.weeks.length).toInt();
    } else {
      selectedWeek = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    return ListenableBuilder(
      listenable: AppStore.I,
      builder: (context, _) {
        final s = AppStore.I;
        final isActive = s.activePlanId == plan.id;
        final week = plan.weeks[selectedWeek - 1];
        final done = s.completedSessions(plan);

        return Scaffold(
          appBar: AppBar(title: Text(plan.name)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.description,
                        style: const TextStyle(height: 1.45, color: C.muted)),
                    const SizedBox(height: 14),
                    if (isActive) ...[
                      LinearProgressIndicator(
                        value: plan.totalSessions == 0
                            ? 0
                            : done / plan.totalSessions,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: C.surface2,
                        color: C.accent,
                      ),
                      const SizedBox(height: 8),
                      Text('$done of ${plan.totalSessions} sessions done',
                          style: const TextStyle(color: C.muted, fontSize: 13)),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => _confirmStop(context),
                          style: TextButton.styleFrom(foregroundColor: C.warn),
                          child: const Text('Stop this plan'),
                        ),
                      ),
                    ] else
                      FilledButton(
                        style: primaryButton(),
                        onPressed: () {
                          AppStore.I.startPlan(plan.id);
                          setState(() => selectedWeek = 1);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Plan started. Good luck! 💪')),
                          );
                        },
                        child: const Text('Start this plan'),
                      ),
                  ],
                ),
              ),
              const SectionHeader('Weeks'),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: plan.weeks.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final n = i + 1;
                    final sel = n == selectedWeek;
                    final isCurrent = isActive && n == s.currentWeek;
                    return ChoiceChip(
                      label: Text(isCurrent ? 'W$n •' : 'W$n'),
                      selected: sel,
                      showCheckmark: false,
                      selectedColor: C.accent,
                      backgroundColor: C.surface2,
                      side: BorderSide.none,
                      labelStyle: TextStyle(
                        color: sel ? Colors.black : Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                      onSelected: (_) => setState(() => selectedWeek = n),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Week $selectedWeek · ${week.focus}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text('${week.totalKm.toStringAsFixed(1)} km',
                      style: const TextStyle(
                          color: C.accent, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 12),
              for (final session in week.sessions) ...[
                _sessionTile(s, plan, week, session, isActive),
                const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _sessionTile(AppStore s, TrainingPlan plan, PlanWeek week,
      PlanSession session, bool isActive) {
    final done = s.isDone(plan.id, week.number, session.day);
    final color = sessionColor(session.type);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(dayName(session.day).toUpperCase(),
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 12)),
                const SizedBox(height: 2),
                Icon(
                  session.km > 0
                      ? Icons.directions_run_rounded
                      : Icons.fitness_center_rounded,
                  color: color,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.km > 0
                      ? '${session.title} · ${session.km.toStringAsFixed(1)} km'
                      : session.title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(session.detail,
                    style: const TextStyle(
                        color: C.muted, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          if (isActive)
            IconButton(
              onPressed: () => AppStore.I.toggleSession(
                  AppStore.sessionKey(plan.id, week.number, session.day)),
              icon: Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: done ? C.accent : C.muted,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmStop(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: const Text('Stop this plan?'),
        content: const Text('Your progress in this plan will be reset.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep going')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: C.warn),
              child: const Text('Stop plan')),
        ],
      ),
    );
    if (ok == true) AppStore.I.stopPlan();
  }
}
