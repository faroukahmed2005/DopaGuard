import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/rules_config.dart';
import '../../../core/network/connection_repository.dart';
import '../../../core/utils/format.dart';
import '../../plan/data/plan_repository.dart';
import '../data/device_repository.dart';

/// App-wide device settings (theme, modes, app lists). Lives above the router.
class SettingsCubit extends Cubit<DeviceSettings> {
  SettingsCubit(this._repo, this._plan, this._connection) : super(_repo.current);

  final DeviceRepository _repo;
  final PlanRepository _plan;
  final ConnectionRepository _connection;

  /// Today's plan (limit, baseline) for the Settings rows.
  Future<DayPlan> todayPlan() => _plan.today();

  Future<bool> serverOnline() => _connection.isServerOnline();

  Future<void> _save(DeviceSettings s) async {
    emit(s);
    try {
      emit(await _repo.save(s));
    } catch (_) {
      // Offline: keep the local change; it syncs later.
    }
  }

  Future<void> reload() async => emit(await _repo.load());

  void setTheme(ThemeMode m) => _save(state.copyWith(theme: m));

  /// Gaming Mode changes apply from the next wake (`gaming_mode_next`).
  void setGamingNext(bool on) => _save(state.copyWith(gamingModeNext: on));

  void turnFocusOn() => _save(state.copyWith(focusMode: true, focusModeOffAt: () => null));

  /// Takes effect 24 h later; can be cancelled meanwhile.
  void requestFocusOff() => _save(state.copyWith(
      focusModeOffAt: () => DateTime.now().add(const Duration(hours: RulesConfig.focusOffDelayHours))));

  void cancelFocusOff() => _save(state.copyWith(focusModeOffAt: () => null));

  void setTracked(List<String> packages) => _save(state.copyWith(trackedPackages: packages));

  /// "It's useful": removes from every locked list, never suggested again.
  void trust(String package) => _save(state.copyWith(
        trustedPackages: {...state.trustedPackages, package}.toList(),
        trackedPackages: state.trackedPackages.where((p) => p != package).toList(),
        autoAddedPackages: state.autoAddedPackages.where((p) => p != package).toList(),
      ));

  void untrust(String package) =>
      _save(state.copyWith(trustedPackages: state.trustedPackages.where((p) => p != package).toList()));

  void setWakeAuto() => _save(state.copyWith(wakeMode: 'auto', wakeFixed: () => null));
  void setWakeFixed(TimeOfDay t) => _save(state.copyWith(wakeMode: 'fixed', wakeFixed: () => toHhMm(t)));
  void setSleep(TimeOfDay t) => _save(state.copyWith(sleepFixed: () => toHhMm(t)));

  void setPaused(bool v) => _save(state.copyWith(trackingPaused: v));
  void setApiUrl(String url) => _save(state.copyWith(apiUrl: url));

  Future<void> deleteAll() async {
    await _repo.deleteAll();
    emit(_repo.current);
  }
}
