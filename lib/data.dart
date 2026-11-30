import 'dart:math';
import 'package:flutter/material.dart';

// ───────────────────────── Training plans ─────────────────────────

class PlanSession {
  final int day; // 1 = Monday ... 7 = Sunday
  final String type; // Easy run | Intervals | Tempo | Strength | Long run
  final String title;
  final double km; // 0 for non-run sessions
  final String detail;

  const PlanSession({
    required this.day,
    required this.type,
    required this.title,
    required this.km,
    required this.detail,
  });
}

class PlanWeek {
  final int number;
  final String focus;
  final List<PlanSession> sessions;

  const PlanWeek({
    required this.number,
    required this.focus,
    required this.sessions,
  });

  double get totalKm => sessions.fold<double>(0, (a, s) => a + s.km);
}

class TrainingPlan {
  final String id;
  final String name;
  final String level;
  final String tagline;
  final String description;
  final List<PlanWeek> weeks;

  const TrainingPlan({
    required this.id,
    required this.name,
    required this.level,
    required this.tagline,
    required this.description,
    required this.weeks,
  });

  int get totalSessions => weeks.fold<int>(0, (a, w) => a + w.sessions.length);
  double get totalKm => weeks.fold<double>(0, (a, w) => a + w.totalKm);
}

double _round(double v) => (v * 2).round() / 2;

String _intervals(int w) {
  final reps = min(10, 4 + w ~/ 2);
  return 'Warm up 10 min easy. Then $reps × 400 m fast (around 5K effort) with '
      '90 sec easy jog between each. Cool down 10 min.';
}

String _tempo(int w) {
  final mins = min(30, 12 + w * 2);
  return 'Warm up 10 min easy. Then $mins min at a comfortably hard "tempo" '
      'pace – you can only speak a few words. Cool down 10 min.';
}

TrainingPlan _build({
  required String id,
  required String name,
  required String level,
  required String tagline,
  required String description,
  required int weeks,
  required double startLong,
  required double peakLong,
}) {
  final out = <PlanWeek>[];
  for (var w = 1; w <= weeks; w++) {
    final t = weeks == 1 ? 1.0 : (w - 1) / (weeks - 1);
    var long = startLong + (peakLong - startLong) * t;
    var focus = w <= weeks ~/ 2 ? 'Build your base' : 'Build strength & endurance';
    if (w % 4 == 0 && w != weeks) {
      long *= 0.75;
      focus = 'Recovery week';
    }
    if (w == weeks) {
      long = peakLong * 0.6;
      focus = 'Taper & race week';
    }
    long = _round(long);
    final easy = _round(min(12.0, max(3.0, long * 0.5)));
    final quality = _round(min(14.0, max(3.0, long * 0.6)));
    final intervals = w.isOdd;

    out.add(PlanWeek(number: w, focus: focus, sessions: [
      PlanSession(
        day: 2,
        type: 'Easy run',
        title: 'Easy run',
        km: easy,
        detail: 'Relaxed, conversational pace. You should be able to speak '
            'full sentences the whole time.',
      ),
      PlanSession(
        day: 4,
        type: intervals ? 'Intervals' : 'Tempo',
        title: intervals ? 'Speed intervals' : 'Tempo run',
        km: quality,
        detail: intervals ? _intervals(w) : _tempo(w),
      ),
      const PlanSession(
        day: 6,
        type: 'Strength',
        title: 'Strength & core',
        km: 0,
        detail: '25–30 min of strength work. Open the Workouts tab and pick '
            '"Runner\'s Legs" or "Core Crusher".',
      ),
      PlanSession(
        day: 7,
        type: 'Long run',
        title: 'Long run',
        km: long,
        detail: 'Slow and steady – walk breaks are fine. Focus on time on '
            'your feet and sip water along the way.',
      ),
    ]));
  }
  return TrainingPlan(
    id: id,
    name: name,
    level: level,
    tagline: tagline,
    description: description,
    weeks: out,
  );
}

final List<TrainingPlan> plans = [
  _build(
    id: '5k',
    name: '5K Starter',
    level: 'Beginner',
    tagline: 'Run your first 5K in 6 weeks',
    description:
        'A gentle plan for new runners. Four sessions a week mixing easy runs, '
        'light speed work, strength and a weekly long run.',
    weeks: 6,
    startLong: 3,
    peakLong: 5,
  ),
  _build(
    id: '10k',
    name: '10K Builder',
    level: 'Intermediate',
    tagline: 'Build stamina for 10 km in 8 weeks',
    description:
        'For runners who can already jog 5 km. Adds structured intervals and '
        'tempo runs to push your pace and endurance.',
    weeks: 8,
    startLong: 5,
    peakLong: 10,
  ),
  _build(
    id: 'half',
    name: 'Half Marathon',
    level: 'Intermediate',
    tagline: '21.1 km ready in 10 weeks',
    description:
        'A steady build-up of your long run with recovery weeks and a proper '
        'taper so you arrive at the start line fresh.',
    weeks: 10,
    startLong: 8,
    peakLong: 18,
  ),
  _build(
    id: 'marathon',
    name: 'Marathon',
    level: 'Advanced',
    tagline: 'Go the full 42.2 km in 12 weeks',
    description:
        'For experienced runners with a solid base. High-quality sessions, '
        'big long runs and planned recovery.',
    weeks: 12,
    startLong: 12,
    peakLong: 32,
  ),
];

TrainingPlan? planById(String? id) {
  if (id == null) return null;
  for (final p in plans) {
    if (p.id == id) return p;
  }
  return null;
}

// ───────────────────────── Workouts ─────────────────────────

class Exercise {
  final String name;
  final String how;
  final int sets;
  final int reps; // used when seconds == 0
  final int seconds; // > 0 means timed exercise

  const Exercise(
    this.name,
    this.how, {
    this.sets = 3,
    this.reps = 0,
    this.seconds = 0,
  });

  String get prescription =>
      seconds > 0 ? '$sets × $seconds s' : '$sets × $reps reps';
}

class WorkoutDef {
  final String id;
  final String title;
  final String category; // Strength | Core | HIIT | Mobility
  final String level;
  final int minutes;
  final IconData icon;
  final String description;
  final List<Exercise> exercises;

  const WorkoutDef({
    required this.id,
    required this.title,
    required this.category,
    required this.level,
    required this.minutes,
    required this.icon,
    required this.description,
    required this.exercises,
  });
}

const List<String> workoutCategories = [
  'All',
  'Strength',
  'Core',
  'HIIT',
  'Mobility',
];

const List<WorkoutDef> workoutLibrary = [
  WorkoutDef(
    id: 'full',
    title: 'Full Body Strength',
    category: 'Strength',
    level: 'Beginner',
    minutes: 25,
    icon: Icons.fitness_center_rounded,
    description: 'Simple bodyweight moves that build all-round strength. '
        'No equipment needed.',
    exercises: [
      Exercise('Bodyweight squats',
          'Feet shoulder-width apart. Sit hips back and down, chest up, '
          'knees tracking over toes.',
          reps: 12),
      Exercise('Push-ups',
          'Hands under shoulders, body in a straight line. Drop to your knees '
          'if needed.',
          reps: 10),
      Exercise('Glute bridges',
          'Lie on your back, knees bent. Drive through heels and squeeze '
          'glutes at the top.',
          reps: 15),
      Exercise('Reverse lunges',
          'Step back, lower until both knees are about 90°, push through the '
          'front heel to stand.',
          reps: 10),
      Exercise('Plank',
          'Forearms on the floor, body in a straight line, core tight. '
          'Breathe steadily.',
          seconds: 30),
      Exercise('Superman hold',
          'Lie face down, lift arms and legs a few cm and hold.',
          seconds: 20),
    ],
  ),
  WorkoutDef(
    id: 'legs',
    title: "Runner's Legs",
    category: 'Strength',
    level: 'Intermediate',
    minutes: 22,
    icon: Icons.directions_run_rounded,
    description: 'Targets glutes, quads, hamstrings and calves to make you '
        'a stronger, more injury-resistant runner.',
    exercises: [
      Exercise('Walking lunges',
          'Long step forward, lower the back knee close to the floor, then '
          'step through.',
          reps: 12),
      Exercise('Single-leg deadlift',
          'Hinge at the hip, extend one leg behind you, keep your back flat. '
          'Reps per leg.',
          reps: 10),
      Exercise('Calf raises',
          'Rise onto your toes slowly, pause, lower with control.',
          reps: 15),
      Exercise('Wall sit',
          'Back against a wall, thighs parallel to the floor. Hold.',
          seconds: 40),
      Exercise('Step-ups',
          'Use a sturdy chair or step. Drive through the heel. Reps per leg.',
          reps: 10),
      Exercise('Side lunges',
          'Step wide to the side, sit back into the hip, keep the other leg '
          'straight.',
          reps: 10),
    ],
  ),
  WorkoutDef(
    id: 'core',
    title: 'Core Crusher',
    category: 'Core',
    level: 'Beginner',
    minutes: 15,
    icon: Icons.accessibility_new_rounded,
    description: 'A strong core keeps your running form tight when you get '
        'tired.',
    exercises: [
      Exercise('Plank',
          'Elbows under shoulders, squeeze glutes and abs.',
          seconds: 40),
      Exercise('Bicycle crunches',
          'Slowly bring opposite elbow to opposite knee.',
          reps: 20),
      Exercise('Dead bug',
          'On your back, lower opposite arm and leg while keeping your lower '
          'back pressed down.',
          reps: 12),
      Exercise('Mountain climbers',
          'From a high plank, drive knees to chest quickly.',
          seconds: 30),
      Exercise('Russian twists',
          'Seated, lean back slightly and rotate side to side.',
          reps: 20),
      Exercise('Leg raises',
          'Lie flat, keep legs straight and lift to 90°, lower slowly.',
          reps: 12),
    ],
  ),
  WorkoutDef(
    id: 'hiit',
    title: '12-Min HIIT Blast',
    category: 'HIIT',
    level: 'Advanced',
    minutes: 12,
    icon: Icons.bolt_rounded,
    description: 'Short, sharp and sweaty. 40 seconds of work with short '
        'rests – great on days you are short on time.',
    exercises: [
      Exercise('Jumping jacks', 'Light on your feet, full range of motion.',
          sets: 2, seconds: 40),
      Exercise('High knees', 'Drive knees up to hip height, pump your arms.',
          sets: 2, seconds: 40),
      Exercise('Burpees',
          'Squat, jump back to plank, push-up, jump in, jump up.',
          sets: 2, seconds: 40),
      Exercise('Squat jumps', 'Squat low, explode up, land softly.',
          sets: 2, seconds: 40),
      Exercise('Mountain climbers', 'Fast knees, hips low.',
          sets: 2, seconds: 40),
      Exercise('Skaters', 'Leap side to side, land on one leg.',
          sets: 2, seconds: 40),
    ],
  ),
  WorkoutDef(
    id: 'stretch',
    title: 'Post-Run Stretch',
    category: 'Mobility',
    level: 'Beginner',
    minutes: 10,
    icon: Icons.self_improvement_rounded,
    description: 'Cool down, release tight muscles and help recovery after '
        'every run.',
    exercises: [
      Exercise('Standing quad stretch',
          'Pull your heel to your glute, knees together. Switch legs on the '
          'second set.',
          sets: 2, seconds: 30),
      Exercise('Hamstring stretch',
          'Heel forward, hinge at the hips with a flat back.',
          sets: 2, seconds: 30),
      Exercise('Calf stretch',
          'Hands on a wall, back leg straight, heel pressed down.',
          sets: 2, seconds: 30),
      Exercise('Hip flexor stretch',
          'Low lunge, tuck your pelvis and gently push the hips forward.',
          sets: 2, seconds: 30),
      Exercise('Figure-four stretch',
          'On your back, cross ankle over knee and pull the leg toward you.',
          sets: 2, seconds: 30),
      Exercise("Child's pose",
          'Sit back on your heels, arms long in front, breathe slowly.',
          sets: 1, seconds: 45),
    ],
  ),
  WorkoutDef(
    id: 'upper',
    title: 'Upper Body Basics',
    category: 'Strength',
    level: 'Beginner',
    minutes: 18,
    icon: Icons.sports_gymnastics_rounded,
    description: 'Balance out your running with chest, shoulders, arms and '
        'back work using only bodyweight.',
    exercises: [
      Exercise('Push-ups', 'Keep your body straight, chest to the floor.',
          reps: 10),
      Exercise('Chair dips',
          'Hands on a chair behind you, bend elbows to 90° and press up.',
          reps: 10),
      Exercise('Pike push-ups',
          'Hips high in an inverted V, lower your head toward the floor.',
          reps: 8),
      Exercise('Plank shoulder taps',
          'In a high plank, tap each shoulder without rocking your hips.',
          reps: 16),
      Exercise('Superman pulls',
          'Face down, lift chest and pull elbows back toward your ribs.',
          reps: 12),
    ],
  ),
];
