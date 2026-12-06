import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

/// The 5 Android permissions (file 05, screen 4).
enum AppPermission {
  usageAccess('Usage access', 'See how long you spend in each app.'),
  accessibility('Accessibility', 'Count scrolls. We never read what you type.'),
  overlay('Display over apps', 'Show the lock screen over limited apps.'),
  notifications('Notifications', 'Your morning plan, warnings and the survey.'),
  battery('Battery', 'Keep tracking on in the background.');

  const AppPermission(this.title, this.description);

  final String title;
  final String description;
}

class InstalledApp {
  const InstalledApp({required this.package, required this.name, required this.subtitle, this.isGame = false});

  final String package;
  final String name;
  final String subtitle;
  final bool isGame;
}

/// Known fast-content apps, pre-checked in Setup (file 01 §1).
const kDefaultFastPackages = {
  'com.zhiliaoapp.musically',
  'com.ss.android.ugc.trill',
  'com.instagram.android',
  'com.google.android.youtube',
  'com.facebook.katana',
  'com.snapchat.android',
};

/// The phone's native layer (MainActivity.kt over `dopaguard/native`): permissions, installed apps,
/// live usage, and the background service that tracks, locks and syncs on its own.
/// Only data-layer code talks to it.
class PlatformService {
  PlatformService() {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'openRoute' && call.arguments is String) _routes.add(call.arguments as String);
    });
  }

  static const _ch = MethodChannel('dopaguard/native');
  final _routes = StreamController<String>.broadcast();
  final Map<String, InstalledApp> _apps = {};

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) => _ch.invokeMethod<T>(method, args);

  Future<Map<AppPermission, bool>> permissionStatus() async {
    final m = await _call<Map>('permissions') ?? const {};
    return {for (final p in AppPermission.values) p: m[p.name] == true};
  }

  /// Opens the Android settings page for [p].
  Future<void> openPermissionSettings(AppPermission p) => _call('openPermission', {'name': p.name});

  /// App info page (for "Allow restricted settings").
  Future<void> openAppInfo() => _call('openPermission', {'name': 'appInfo'});

  Future<List<InstalledApp>> installedApps() async {
    final list = await _call<List>('installedApps') ?? const [];
    final apps = [
      for (final e in list.cast<Map>())
        InstalledApp(
          package: e['package'] as String,
          name: e['name'] as String,
          subtitle: e['category'] as String? ?? 'App',
          isGame: e['isGame'] == true,
        ),
    ];
    _apps
      ..clear()
      ..addEntries(apps.map((a) => MapEntry(a.package, a)));
    return apps;
  }

  /// Minutes in the foreground today, per package (live counters).
  Future<Map<String, int>> usageToday() async =>
      (await _call<Map>('usageToday') ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toInt()));

  /// Packages Android marks as games (`CATEGORY_GAME`).
  Future<Set<String>> gamePackages() async {
    if (_apps.isEmpty) await installedApps();
    return {for (final a in _apps.values) if (a.isGame) a.package};
  }

  /// Display name for a package.
  String appName(String package) => _apps[package]?.name ?? package.split('.').last;

  /// Server + device settings the background service needs (it syncs on its own).
  Future<void> configure({required String apiUrl, required String? deviceId, required List<String> tracked, String? wakeFixed, required bool paused}) =>
      _call('configure', {'apiUrl': apiUrl, 'deviceId': deviceId, 'tracked': tracked, 'wakeFixed': wakeFixed, 'paused': paused});

  Future<void> startTracking() => _call('startTracking');

  /// Today's plan, enforced offline by the native locks.
  Future<void> setPlan(Map<String, dynamic> planJson) => _call('setPlan', {'json': jsonEncode(planJson)});

  /// Number of tasks today (Morning Lock unlocks at 3).
  Future<void> setTasks(int count) => _call('setTasks', {'count': count});

  /// "I need it now" after the countdown: unlocks [package] for 10 minutes.
  Future<void> bypass(String package, String reason) => _call('bypass', {'package': package, 'reason': reason});

  Future<void> logLock(String package, String reason, String action) =>
      _call('logLock', {'package': package, 'reason': reason, 'action': action});

  Future<void> surveyAnswered() => _call('surveyAnswered');

  Future<void> setWake(String day, String hhmm, String source) => _call('setWake', {'day': day, 'time': hhmm, 'source': source});

  /// Upload now; returns an error message or null.
  Future<String?> syncNow() => _call<String>('syncNow');

  Future<void> exportCsv() => _call('exportCsv');

  Future<void> wipe() => _call('wipe');

  /// Route the app was opened with (lock screen, notification), once.
  Future<String?> initialRoute() => _call<String>('initialRoute');

  /// Routes pushed while the app is running (a locked app was opened).
  Stream<String> get routes => _routes.stream;
}
