import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';
import 'models.dart';
import 'utils.dart';

/// Single source of truth for all user data. Persists to SharedPreferences.
class AppStore extends ChangeNotifier {
  AppStore._();
  static final AppStore I = AppStore._();

  late SharedPreferences _p;

  List<RunRecord> runs = [];
  List<WorkoutLog> workouts = [];
  String name = 'Runner';
  double weeklyGoalKm = 20;
  String? activePlanId;
  DateTime? planStart;
  final Set<String> doneSessions = {};

  // ───────────── load / save ─────────────

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    name = _p.getString('name') ?? 'Runner';
    weeklyGoalKm = _p.getDouble('goal') ?? 20;
    activePlanId = _p.getString('plan');
    final ps = _p.getString('planStart');
    planStart = ps == null ? null : DateTime.tryParse(ps);
    doneSessions
      ..clear()
      ..addAll(_p.getStringList('done') ?? const <String>[]);
    try {
      final r = _p.getString('runs');
      if (r != null) {
        runs = (jsonDecode(r) as List)
            .map((e) => RunRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      final w = _p.getString('workouts');
      if (w != null) {
        workouts = (jsonDecode(w) as List)
            .map((e) => WorkoutLog.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      runs = [];
      workouts = [];
    }
    runs.sort((a, b) => b.date.compareTo(a.date));
    workouts.sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> _save() async {
    await _p.setString('name', name);
    await _p.setDouble('goal', weeklyGoalKm);
    if (activePlanId == null) {
      await _p.remove('plan');
      await _p.remove('planStart');
    } else {
      await _p.setString('plan', activePlanId!);
      if (planStart != null) {
        await _p.setString('planStart', planStart!.toIso8601String());
      }
    }
    await _p.setStringList('done', doneSessions.toList());
    await _p.setString('runs', jsonEncode(runs.map((e) => e.toJson()).toList()));
    await _p.setString(
        'workouts', jsonEncode(workouts.map((e) => e.toJson()).toList()));
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  // ───────────── mutations ─────────────

  void setProfile(String newName, double goal) {
    name = newName;
    weeklyGoalKm = goal;
    _changed();
  }

  void addRun(RunRecord r) {
    runs.insert(0, r);
    runs.sort((a, b) => b.date.compareTo(a.date));
    // Auto-complete today's planned run if there is one.
    final plan = activePlan;
    final ts = todaySession();
    if (plan != null && ts != null && ts.km > 0) {
      doneSessions.add(sessionKey(plan.id, currentWeek, ts.day));
    }
    _changed();
  }

  void deleteRun(String id) {
    runs.removeWhere((r) => r.id == id);
    _changed();
  }

  void addWorkout(WorkoutLog w) {
    workouts.insert(0, w);
    workouts.sort((a, b) => b.date.compareTo(a.date));
    _changed();
  }

  void startPlan(String id) {
    activePlanId = id;
    planStart = dayOnly(DateTime.now());
    // forget progress of other plans
    doneSessions.removeWhere((k) => !k.startsWith('$id:'));
    _changed();
  }

  void stopPlan() {
    activePlanId = null;
    planStart = null;
    doneSessions.clear();
    _changed();
  }

  void toggleSession(String key) {
    if (!doneSessions.remove(key)) doneSessions.add(key);
    _changed();
  }

  // ───────────── plan helpers ─────────────

  static String sessionKey(String planId, int week, int day) =>
      '$planId:$week:$day';

  TrainingPlan? get activePlan => planById(activePlanId);

  /// 1-based week number of the active plan (can exceed the plan length).
  int get currentWeek {
    if (planStart == null) return 1;
    final d = daysBetween(mondayOf(planStart!), DateTime.now());
    return d < 0 ? 1 : d ~/ 7 + 1;
  }

  PlanSession? todaySession() {
    final plan = activePlan;
    if (plan == null || planStart == null) return null;
    final w = currentWeek;
    if (w < 1 || w > plan.weeks.length) return null;
    final today = DateTime.now().weekday;
    for (final s in plan.weeks[w - 1].sessions) {
      if (s.day == today) return s;
    }
    return null;
  }

  bool isDone(String planId, int week, int day) =>
      doneSessions.contains(sessionKey(planId, week, day));

  int completedSessions(TrainingPlan plan) =>
      doneSessions.where((k) => k.startsWith('${plan.id}:')).length;

  // ───────────── stats ─────────────

  double get totalKm => runs.fold<double>(0, (a, r) => a + r.distanceKm);
  int get totalSeconds => runs.fold<int>(0, (a, r) => a + r.durationSec);
  int get totalRuns => runs.length;

  double get longestRunKm {
    var best = 0.0;
    for (final r in runs) {
      if (r.distanceKm > best) best = r.distanceKm;
    }
    return best;
  }

  /// Best average pace (sec/km) among runs of at least 1 km. 0 if none.
  double get bestPace {
    var best = 0.0;
    for (final r in runs) {
      if (r.distanceKm < 1) continue;
      final p = r.paceSecPerKm;
      if (best == 0 || p < best) best = p;
    }
    return best;
  }

  double kmBetween(DateTime start, DateTime endExclusive) {
    var sum = 0.0;
    for (final r in runs) {
      if (!r.date.isBefore(start) && r.date.isBefore(endExclusive)) {
        sum += r.distanceKm;
      }
    }
    return sum;
  }

  double get weekKm {
    final m = mondayOf(DateTime.now());
    return kmBetween(m, addDays(m, 7));
  }

  int get runsThisWeek {
    final m = mondayOf(DateTime.now());
    final end = addDays(m, 7);
    return runs.where((r) => !r.date.isBefore(m) && r.date.isBefore(end)).length;
  }

  /// Oldest first, last item = today.
  List<double> kmLast7Days() {
    final today = dayOnly(DateTime.now());
    return [
      for (var i = 6; i >= 0; i--)
        kmBetween(addDays(today, -i), addDays(today, -i + 1)),
    ];
  }

  List<String> last7Labels() {
    final today = dayOnly(DateTime.now());
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return [
      for (var i = 6; i >= 0; i--) letters[addDays(today, -i).weekday - 1],
    ];
  }

  /// Oldest first, last item = current week.
  List<double> kmLastWeeks(int n) {
    final m = mondayOf(DateTime.now());
    return [
      for (var i = n - 1; i >= 0; i--)
        kmBetween(addDays(m, -7 * i), addDays(m, -7 * i + 7)),
    ];
  }

  List<String> lastWeeksLabels(int n) {
    final m = mondayOf(DateTime.now());
    return [
      for (var i = n - 1; i >= 0; i--)
        '${addDays(m, -7 * i).day}/${addDays(m, -7 * i).month}',
    ];
  }

  Set<DateTime> _activityDays() {
    final s = <DateTime>{};
    for (final r in runs) {
      s.add(dayOnly(r.date));
    }
    for (final w in workouts) {
      s.add(dayOnly(w.date));
    }
    return s;
  }

  int get streak {
    final days = _activityDays();
    var d = dayOnly(DateTime.now());
    if (!days.contains(d)) d = addDays(d, -1);
    var n = 0;
    while (days.contains(d)) {
      n++;
      d = addDays(d, -1);
    }
    return n;
  }

  int get longestStreak {
    final list = _activityDays().toList()..sort();
    var best = 0;
    var cur = 0;
    DateTime? prev;
    for (final d in list) {
      if (prev != null && daysBetween(prev, d) == 1) {
        cur++;
      } else {
        cur = 1;
      }
      if (cur > best) best = cur;
      prev = d;
    }
    return best;
  }
}
