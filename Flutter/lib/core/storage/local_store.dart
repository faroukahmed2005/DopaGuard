import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';

/// Small key-value store on the phone.
/// (Raw events, sessions and the upload queue live in the native SQLite database, Store.kt.)
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStore> open() async => LocalStore(await SharedPreferences.getInstance());

  static const _kDeviceId = 'device_id';
  static const _kConsentAt = 'consent_at';
  static const _kOnboarded = 'onboarded';
  static const _kInstallDate = 'install_date';

  String? get deviceId => _prefs.getString(_kDeviceId);

  Future<String> ensureDeviceId() async {
    final existing = deviceId;
    if (existing != null) return existing;
    final id = AppConfig.fixedDeviceId.isNotEmpty ? AppConfig.fixedDeviceId : const Uuid().v4();
    await _prefs.setString(_kDeviceId, id);
    await _prefs.setString(_kInstallDate, DateTime.now().toIso8601String());
    return id;
  }

  DateTime? get consentAt => _date(_kConsentAt);
  Future<void> setConsentAt(DateTime v) => _prefs.setString(_kConsentAt, v.toIso8601String());

  bool get onboarded => _prefs.getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded(bool v) => _prefs.setBool(_kOnboarded, v);

  DateTime? get installDate => _date(_kInstallDate);

  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) => _prefs.setString(key, value);
  bool? getBool(String key) => _prefs.getBool(key);
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  Object? getJson(String key) {
    final raw = _prefs.getString(key);
    return raw == null ? null : jsonDecode(raw);
  }

  Future<void> setJson(String key, Object value) => _prefs.setString(key, jsonEncode(value));

  Future<void> remove(String key) => _prefs.remove(key);

  Future<void> clearAll() => _prefs.clear();

  DateTime? _date(String key) {
    final v = _prefs.getString(key);
    return v == null ? null : DateTime.tryParse(v);
  }
}
