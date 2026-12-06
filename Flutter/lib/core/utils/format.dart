import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// "1h 30m", "45m", "2h".
String formatMinutes(int min) {
  if (min < 60) return '${min}m';
  final h = min ~/ 60;
  final m = min % 60;
  return m == 0 ? '${h}h' : '${h}h ${m.toString().padLeft(2, '0')}m';
}

/// "1h", "45 min" — task durations.
String formatDuration(int min) {
  if (min < 60) return '$min min';
  final h = min ~/ 60;
  final m = min % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

String formatTimeOfDay(TimeOfDay t) {
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

/// "HH:MM" (API) → TimeOfDay.
TimeOfDay? parseHhMm(String? s) {
  if (s == null || !s.contains(':')) return null;
  final p = s.split(':');
  return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
}

String toHhMm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String formatHhMm(String? s) {
  final t = parseHhMm(s);
  return t == null ? '—' : formatTimeOfDay(t);
}

String apiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String longDate(DateTime d) => DateFormat('EEEE, MMMM d').format(d);
String shortDate(DateTime d) => DateFormat('EEE, MMM d').format(d);
String weekdayShort(DateTime d) => DateFormat('EEE').format(d);

int toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;
TimeOfDay fromMinutes(int m) => TimeOfDay(hour: (m ~/ 60) % 24, minute: m % 60);
