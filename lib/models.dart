class RunRecord {
  final String id;
  final DateTime date;
  final double distanceKm;
  final int durationSec;
  final List<List<double>> route; // [[lat, lng], ...]

  const RunRecord({
    required this.id,
    required this.date,
    required this.distanceKm,
    required this.durationSec,
    required this.route,
  });

  double get paceSecPerKm => distanceKm > 0.01 ? durationSec / distanceKm : 0;
  int get calories => (distanceKm * 65).round();

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'km': distanceKm,
        'sec': durationSec,
        'route': route,
      };

  factory RunRecord.fromJson(Map<String, dynamic> j) => RunRecord(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        distanceKm: (j['km'] as num).toDouble(),
        durationSec: (j['sec'] as num).toInt(),
        route: (j['route'] as List)
            .map((p) =>
                (p as List).map((v) => (v as num).toDouble()).toList())
            .toList(),
      );
}

class WorkoutLog {
  final String id;
  final DateTime date;
  final String title;
  final int minutes;
  final int calories;

  const WorkoutLog({
    required this.id,
    required this.date,
    required this.title,
    required this.minutes,
    required this.calories,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'title': title,
        'min': minutes,
        'cal': calories,
      };

  factory WorkoutLog.fromJson(Map<String, dynamic> j) => WorkoutLog(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        title: j['title'] as String,
        minutes: (j['min'] as num).toInt(),
        calories: (j['cal'] as num).toInt(),
      );
}
