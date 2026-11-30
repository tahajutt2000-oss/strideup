String _two(int n) => n.toString().padLeft(2, '0');

/// 3725 -> "1:02:05", 125 -> "02:05"
String fmtDuration(int sec) {
  final h = sec ~/ 3600;
  final m = (sec % 3600) ~/ 60;
  final s = sec % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(s)}' : '${_two(m)}:${_two(s)}';
}

/// Seconds per km -> "5:32"
String fmtPace(double secPerKm) {
  if (secPerKm.isNaN || secPerKm.isInfinite || secPerKm <= 0 || secPerKm > 3600) {
    return '--:--';
  }
  final total = secPerKm.round();
  return '${total ~/ 60}:${_two(total % 60)}';
}

/// 9000 -> "2h 30m"
String fmtHours(int sec) {
  final h = sec ~/ 3600;
  final m = (sec % 3600) ~/ 60;
  if (h == 0) return '${m}m';
  return '${h}h ${m}m';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _daysLong = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];

String dayName(int weekday) => _days[weekday - 1];
String dayNameLong(int weekday) => _daysLong[weekday - 1];

String fmtDate(DateTime d) => '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

String fmtDateTime(DateTime d) =>
    '${fmtDate(d)} · ${_two(d.hour)}:${_two(d.minute)}';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
DateTime mondayOf(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

/// Whole calendar days from [a] to [b] (DST safe).
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;
