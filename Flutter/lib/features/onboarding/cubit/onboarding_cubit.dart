import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/platform/platform_service.dart';
import '../../../core/storage/local_store.dart';
import '../../settings/data/device_repository.dart';

class OnboardingState {
  const OnboardingState({
    this.agreed = false,
    this.permissions = const {},
    this.appsLoading = true,
    this.apps = const [],
    this.selected = const {},
    this.query = '',
    this.wakeAuto = true,
    this.wakeTime = const TimeOfDay(hour: 7, minute: 30),
    this.sleepTime = const TimeOfDay(hour: 23, minute: 30),
    this.submitting = false,
  });

  final bool agreed;
  final Map<AppPermission, bool> permissions;
  final bool appsLoading;
  final List<InstalledApp> apps;
  final Set<String> selected;
  final String query;
  final bool wakeAuto;
  final TimeOfDay wakeTime;
  final TimeOfDay sleepTime;
  final bool submitting;

  int get grantedCount => permissions.values.where((v) => v).length;
  bool get allGranted => permissions.length == AppPermission.values.length && grantedCount == permissions.length;

  OnboardingState copyWith({
    bool? agreed,
    Map<AppPermission, bool>? permissions,
    bool? appsLoading,
    List<InstalledApp>? apps,
    Set<String>? selected,
    String? query,
    bool? wakeAuto,
    TimeOfDay? wakeTime,
    TimeOfDay? sleepTime,
    bool? submitting,
  }) =>
      OnboardingState(
        agreed: agreed ?? this.agreed,
        permissions: permissions ?? this.permissions,
        appsLoading: appsLoading ?? this.appsLoading,
        apps: apps ?? this.apps,
        selected: selected ?? this.selected,
        query: query ?? this.query,
        wakeAuto: wakeAuto ?? this.wakeAuto,
        wakeTime: wakeTime ?? this.wakeTime,
        sleepTime: sleepTime ?? this.sleepTime,
        submitting: submitting ?? this.submitting,
      );
}

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit({required this.platform, required this.device, required this.store}) : super(const OnboardingState());

  final PlatformService platform;
  final DeviceRepository device;
  final LocalStore store;

  void toggleAgreed() => emit(state.copyWith(agreed: !state.agreed));

  Future<void> acceptConsent() async {
    await store.ensureDeviceId();
    await store.setConsentAt(DateTime.now());
  }

  /// Re-checked when the screen resumes (the user comes back from Android settings).
  Future<void> refreshPermissions() async => emit(state.copyWith(permissions: await platform.permissionStatus()));

  Future<void> grant(AppPermission p) async {
    await platform.openPermissionSettings(p);
    await refreshPermissions();
  }

  Future<void> loadApps() async {
    if (state.apps.isNotEmpty) return;
    emit(state.copyWith(appsLoading: true));
    final apps = await platform.installedApps();
    // Known fast apps and games are pre-checked.
    final pre = {for (final a in apps) if (kDefaultFastPackages.contains(a.package) || a.isGame) a.package};
    emit(state.copyWith(appsLoading: false, apps: apps, selected: pre));
  }

  void toggleApp(String package) {
    final s = {...state.selected};
    s.contains(package) ? s.remove(package) : s.add(package);
    emit(state.copyWith(selected: s));
  }

  void search(String q) => emit(state.copyWith(query: q));

  void setWakeAuto(bool auto) => emit(state.copyWith(wakeAuto: auto));
  void setWakeTime(TimeOfDay t) => emit(state.copyWith(wakeTime: t));
  void setSleepTime(TimeOfDay t) => emit(state.copyWith(sleepTime: t));

  String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// `POST /devices/register` → Dashboard in baseline mode.
  Future<void> finish({bool skippedTimes = false}) async {
    emit(state.copyWith(submitting: true));
    try {
      await device.register(
        trackedPackages: state.selected.toList(),
        wakeMode: state.wakeAuto ? 'auto' : 'fixed',
        wakeFixed: state.wakeAuto || skippedTimes ? null : _hhmm(state.wakeTime),
        sleepFixed: skippedTimes ? null : _hhmm(state.sleepTime),
      );
    } catch (_) {
      // Offline: DeviceRepository.load() registers on the next start.
    }
    await store.setOnboarded(true);
    emit(state.copyWith(submitting: false));
  }
}
