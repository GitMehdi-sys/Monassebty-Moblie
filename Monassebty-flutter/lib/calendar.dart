import 'package:timezone/data/latest.dart' as database;
import 'package:timezone/timezone.dart' as tz;

final _zone = _morocco();
tz.Location _morocco() {
  database.initializeTimeZones();
  return tz.getLocation('Africa/Casablanca');
}

DateTime? _server;
final _elapsed = Stopwatch();
void syncClock(String time) {
  _server = DateTime.parse(time);
  _elapsed
    ..reset()
    ..start();
}

DateTime get today {
  final instant = _server?.add(_elapsed.elapsed) ?? DateTime.now();
  final local = tz.TZDateTime.from(instant, _zone);
  return DateTime(local.year, local.month, local.day);
}

String dayKey(DateTime date) => date.toIso8601String().substring(0, 10);
