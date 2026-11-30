import 'dart:async';

import 'package:flutter/material.dart';

import '../data.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  String category = 'All';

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
    final list = workoutLibrary
        .where((w) => category == 'All' || w.category == category)
        .toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            const Text('Workouts',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Strength, core and mobility to support your running.',
                style: TextStyle(color: C.muted)),
            const SizedBox(height: 16),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: workoutCategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = workoutCategories[i];
                  final sel = c == category;
                  return ChoiceChip(
                    label: Text(c),
                    selected: sel,
                    showCheckmark: false,
                    selectedColor: C.accent,
                    backgroundColor: C.surface2,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      color: sel ? Colors.black : Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                    onSelected: (_) => setState(() => category = c),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            for (final w in list) ...[
              AppCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => WorkoutDetailScreen(workout: w)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: C.accent.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(w.icon, color: C.accent, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(w.title,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Pill(
                                  icon: Icons.timer_outlined,
                                  text: '${w.minutes} min'),
                              Pill(text: w.level, color: _levelColor(w.level)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: C.muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Detail ─────────────────────────

class WorkoutDetailScreen extends StatelessWidget {
  final WorkoutDef workout;
  const WorkoutDetailScreen({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    final w = workout;
    return Scaffold(
      appBar: AppBar(title: Text(w.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Pill(icon: Icons.timer_outlined, text: '${w.minutes} min'),
                    Pill(text: w.level, color: C.accent),
                    Pill(text: '${w.exercises.length} exercises', color: C.accent2),
                  ],
                ),
                const SizedBox(height: 12),
                Text(w.description,
                    style: const TextStyle(color: C.muted, height: 1.45)),
              ],
            ),
          ),
          const SectionHeader('Exercises'),
          for (var i = 0; i < w.exercises.length; i++) ...[
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: C.surface2,
                    child: Text('${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(w.exercises[i].name,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(w.exercises[i].prescription,
                            style: const TextStyle(
                                color: C.accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(w.exercises[i].how,
                            style: const TextStyle(
                                color: C.muted, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            style: primaryButton(),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => WorkoutPlayerScreen(workout: w)),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start workout'),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Player ─────────────────────────

class _Step {
  final String title;
  final String hint;
  final String badge;
  final int seconds; // > 0 = timed
  final int reps; // used when seconds == 0
  final bool rest;
  const _Step({
    required this.title,
    required this.hint,
    required this.badge,
    required this.seconds,
    required this.reps,
    required this.rest,
  });
}

List<_Step> _buildSteps(WorkoutDef w) {
  final steps = <_Step>[];
  for (var i = 0; i < w.exercises.length; i++) {
    final e = w.exercises[i];
    for (var s = 1; s <= e.sets; s++) {
      steps.add(_Step(
        title: e.name,
        hint: e.how,
        badge: 'Set $s of ${e.sets}',
        seconds: e.seconds,
        reps: e.reps,
        rest: false,
      ));
      final isLast = i == w.exercises.length - 1 && s == e.sets;
      if (!isLast) {
        final nextName = s < e.sets ? e.name : w.exercises[i + 1].name;
        steps.add(_Step(
          title: 'Rest',
          hint: 'Next up: $nextName',
          badge: 'Breathe',
          seconds: 20,
          reps: 0,
          rest: true,
        ));
      }
    }
  }
  return steps;
}

class WorkoutPlayerScreen extends StatefulWidget {
  final WorkoutDef workout;
  const WorkoutPlayerScreen({super.key, required this.workout});

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  late final List<_Step> steps;
  int idx = 0;
  int remaining = 0;
  int totalElapsed = 0;
  bool paused = false;
  bool finished = false;
  int savedMinutes = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    steps = _buildSteps(widget.workout);
    remaining = steps[0].seconds;
    timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _tick() {
    if (paused || finished || !mounted) return;
    setState(() {
      totalElapsed++;
      if (steps[idx].seconds > 0) {
        remaining--;
        if (remaining <= 0) _next();
      }
    });
  }

  /// Call inside setState or from a button handler wrapped in setState.
  void _next() {
    if (idx >= steps.length - 1) {
      _finish();
      return;
    }
    idx++;
    remaining = steps[idx].seconds;
  }

  void _finish() {
    timer?.cancel();
    finished = true;
    final minutes = (totalElapsed / 60).round().clamp(1, 600).toInt();
    savedMinutes = minutes;
    AppStore.I.addWorkout(WorkoutLog(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: DateTime.now(),
      title: widget.workout.title,
      minutes: minutes,
      calories: minutes * 7,
    ));
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: const Text('End workout?'),
        content: const Text('Your progress for this session will not be saved.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep going')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: C.warn),
              child: const Text('End')),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: finished ? () => Navigator.pop(context) : _confirmExit,
        ),
        title: Text(widget.workout.title),
      ),
      body: SafeArea(child: finished ? _done() : _stepView()),
    );
  }

  Widget _done() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 72)),
          const SizedBox(height: 12),
          const Text('Workout complete!',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            '$savedMinutes min · ~${savedMinutes * 7} kcal',
            style: const TextStyle(color: C.muted, fontSize: 16),
          ),
          const SizedBox(height: 36),
          FilledButton(
            style: primaryButton(),
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _stepView() {
    final step = steps[idx];
    final timed = step.seconds > 0;
    final color = step.rest ? C.accent2 : C.accent;
    final progress = timed ? remaining / step.seconds : 1.0;
    final overall = idx / steps.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: overall,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: C.surface2,
            color: C.accent,
          ),
          const SizedBox(height: 22),
          Pill(text: step.badge, color: color),
          const SizedBox(height: 14),
          Text(
            step.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 28),
          Ring(
            size: 220,
            stroke: 14,
            color: color,
            progress: progress,
            child: timed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$remaining',
                          style: const TextStyle(
                              fontSize: 72, fontWeight: FontWeight.w900)),
                      const Text('seconds', style: TextStyle(color: C.muted)),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${step.reps}',
                          style: const TextStyle(
                              fontSize: 72, fontWeight: FontWeight.w900)),
                      const Text('reps', style: TextStyle(color: C.muted)),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              child: Text(
                step.hint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: C.muted, fontSize: 15, height: 1.45),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (timed) ...[
                roundButton(
                  icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  onTap: () => setState(() => paused = !paused),
                  color: C.surface2,
                  iconColor: Colors.white,
                  size: 64,
                ),
                const SizedBox(width: 20),
                roundButton(
                  icon: Icons.skip_next_rounded,
                  onTap: () => setState(_next),
                  color: color,
                  size: 76,
                ),
              ] else
                Expanded(
                  child: FilledButton.icon(
                    style: primaryButton(height: 60),
                    onPressed: () => setState(_next),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Done'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
