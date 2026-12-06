import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/rules_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_store.dart';

/// Device settings: what `/devices/me` returns, plus a few phone-only fields.
class DeviceSettings {
  const DeviceSettings({
    this.trackedPackages = const [],
    this.autoAddedPackages = const [],
    this.trustedPackages = const [],
    this.focusMode = false,
    this.focusModeOffAt,
    this.gamingMode = false,
    this.gamingModeNext = false,
    this.wakeMode = 'auto',
    this.wakeFixed,
    this.sleepFixed,
    this.baselineMin,
    this.theme = ThemeMode.system,
    this.trackingPaused = false,
    this.apiUrl = AppConfig.defaultApiUrl,
  });

  final List<String> trackedPackages;
  final List<String> autoAddedPackages;
  final List<String> trustedPackages;
  final bool focusMode;
  final DateTime? focusModeOffAt;
  final bool gamingMode;
  final bool gamingModeNext;
  final String wakeMode;
  final String? wakeFixed;
  final String? sleepFixed;
  final int? baselineMin;
  final ThemeMode theme;

  // Phone only.
  final bool trackingPaused;
  final String apiUrl;

  /// Limited apps = the user's apps + Focus Mode's (file 01 `is_fast_app`).
  List<String> get limitedPackages => {...trackedPackages, ...autoAddedPackages}.toList();

  /// Focus Mode was turned off and ends at [focusModeOffAt].
  bool get focusEnding => focusMode && focusModeOffAt != null;

  int get bypassMax => focusMode ? RulesConfig.bypassMaxFocus : RulesConfig.bypassMaxPerDay;

  DeviceSettings copyWith({
    List<String>? trackedPackages,
    List<String>? autoAddedPackages,
    List<String>? trustedPackages,
    bool? focusMode,
    DateTime? Function()? focusModeOffAt,
    bool? gamingMode,
    bool? gamingModeNext,
    String? wakeMode,
    String? Function()? wakeFixed,
    String? Function()? sleepFixed,
    int? baselineMin,
    ThemeMode? theme,
    bool? trackingPaused,
    String? apiUrl,
  }) =>
      DeviceSettings(
        trackedPackages: trackedPackages ?? this.trackedPackages,
        autoAddedPackages: autoAddedPackages ?? this.autoAddedPackages,
        trustedPackages: trustedPackages ?? this.trustedPackages,
        focusMode: focusMode ?? this.focusMode,
        focusModeOffAt: focusModeOffAt != null ? focusModeOffAt() : this.focusModeOffAt,
        gamingMode: gamingMode ?? this.gamingMode,
        gamingModeNext: gamingModeNext ?? this.gamingModeNext,
        wakeMode: wakeMode ?? this.wakeMode,
        wakeFixed: wakeFixed != null ? wakeFixed() : this.wakeFixed,
        sleepFixed: sleepFixed != null ? sleepFixed() : this.sleepFixed,
        baselineMin: baselineMin ?? this.baselineMin,
        theme: theme ?? this.theme,
        trackingPaused: trackingPaused ?? this.trackingPaused,
        apiUrl: apiUrl ?? this.apiUrl,
      );

  /// Body for `PATCH /devices/me` (server fields only).
  Map<String, dynamic> toApi() => {
        'tracked_packages': trackedPackages,
        'trusted_packages': trustedPackages,
        'auto_added_packages': autoAddedPackages,
        'focus_mode': focusMode,
        'gaming_mode_next': gamingModeNext,
        'wake_mode': wakeMode,
        'wake_fixed': wakeFixed,
        'sleep_fixed': sleepFixed,
        'theme': theme.name,
      };

  Map<String, dynamic> toJson() => {
        ...toApi(),
        'focus_mode_off_at': focusModeOffAt?.toIso8601String(),
        'gaming_mode': gamingMode,
        'baseline_min': baselineMin,
        'tracking_paused': trackingPaused,
        'api_url': apiUrl,
      };

  factory DeviceSettings.fromJson(Map<String, dynamic> j, {DeviceSettings? local}) => DeviceSettings(
        trackedPackages: List<String>.from(j['tracked_packages'] as List? ?? const []),
        autoAddedPackages: List<String>.from(j['auto_added_packages'] as List? ?? const []),
        trustedPackages: List<String>.from(j['trusted_packages'] as List? ?? const []),
        focusMode: j['focus_mode'] as bool? ?? false,
        focusModeOffAt: DateTime.tryParse(j['focus_mode_off_at'] as String? ?? ''),
        gamingMode: j['gaming_mode'] as bool? ?? false,
        gamingModeNext: j['gaming_mode_next'] as bool? ?? false,
        wakeMode: j['wake_mode'] as String? ?? 'auto',
        wakeFixed: j['wake_fixed'] as String?,
        sleepFixed: j['sleep_fixed'] as String?,
        baselineMin: j['baseline_min'] as int?,
        theme: ThemeMode.values.firstWhere((t) => t.name == j['theme'], orElse: () => ThemeMode.system),
        trackingPaused: j['tracking_paused'] as bool? ?? local?.trackingPaused ?? false,
        apiUrl: j['api_url'] as String? ?? local?.apiUrl ?? AppConfig.defaultApiUrl,
      );
}

const _kSettings = 'device_settings';

/// Device settings: `/devices/me` on the server, with a copy on the phone so it works offline.
class DeviceRepository {
  DeviceRepository(this._api, this._store);

  final ApiClient _api;
  final LocalStore _store;
  DeviceSettings _current = const DeviceSettings();

  /// Cached copy (works offline). Never null after [load].
  DeviceSettings get current => _current;

  Future<DeviceSettings> _cache(DeviceSettings s) async {
    _current = s;
    await _store.setJson(_kSettings, s.toJson());
    return s;
  }

  Future<DeviceSettings> load() async {
    final j = _store.getJson(_kSettings);
    if (j is Map<String, dynamic>) _current = DeviceSettings.fromJson(j);
    final cached = _current;
    if (!_store.onboarded) return cached;
    try {
      final remote = DeviceSettings.fromJson(await _api.getDevice(), local: cached);
      return await _cache(remote.copyWith(theme: cached.theme));
    } on DioException catch (e) {
      // Onboarded offline (or the server's DB was reset): register now with what the phone has.
      if (e.response?.statusCode == 401) {
        try {
          await register(trackedPackages: cached.trackedPackages, wakeMode: cached.wakeMode, wakeFixed: cached.wakeFixed, sleepFixed: cached.sleepFixed);
        } catch (_) {}
      }
      return cached; // offline → cached copy
    } catch (_) {
      return cached;
    }
  }

  /// `POST /devices/register`. Saved on the phone first, so onboarding works offline.
  Future<void> register({required List<String> trackedPackages, required String wakeMode, String? wakeFixed, String? sleepFixed}) async {
    final id = await _store.ensureDeviceId();
    await _cache(_current.copyWith(
      trackedPackages: trackedPackages,
      wakeMode: wakeMode,
      wakeFixed: () => wakeFixed,
      sleepFixed: () => sleepFixed ?? _current.sleepFixed,
    ));
    await _api.registerDevice({
      'device_id': id,
      'app_version': AppConfig.appVersion,
      'consent_at': _store.consentAt?.toIso8601String(),
      'tracked_packages': trackedPackages,
      'wake_mode': wakeMode,
      'wake_fixed': wakeFixed,
      'sleep_fixed': sleepFixed,
    });
  }

  /// `PATCH /devices/me` + local copy.
  Future<DeviceSettings> save(DeviceSettings s) async {
    await _cache(s);
    final remote = DeviceSettings.fromJson(await _api.patchDevice(s.toApi()), local: s);
    return _cache(remote.copyWith(theme: s.theme));
  }

  /// `DELETE /devices/me` + wipes the phone.
  Future<void> deleteAll() async {
    try {
      await _api.deleteDevice();
    } catch (_) {}
    await _store.clearAll();
    _current = const DeviceSettings();
  }
}
