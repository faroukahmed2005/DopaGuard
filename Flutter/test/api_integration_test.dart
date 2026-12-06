// Talks to a running backend. Skipped unless API_URL is given:
//   flutter test test/api_integration_test.dart --dart-define=API_URL=http://localhost:8000/api/v1
import 'dart:io';

import 'package:dopaguard/core/network/api_client.dart';
import 'package:dopaguard/core/platform/platform_service.dart';
import 'package:dopaguard/core/storage/local_store.dart';
import 'package:dopaguard/features/challenges/data/challenges_repository.dart';
import 'package:dopaguard/features/dashboard/data/dashboard_repository.dart';
import 'package:dopaguard/features/plan/data/plan_repository.dart';
import 'package:dopaguard/features/settings/data/device_repository.dart';
import 'package:dopaguard/features/tasks/data/tasks_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const apiUrl = String.fromEnvironment('API_URL');

void main() {
  test('Flutter repositories ↔ FastAPI backend', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // real HTTP to the local server
    // The native layer isn't there in a unit test: answer its calls with nothing.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('dopaguard/native'), (_) async => null);
    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    final platform = PlatformService();
    final api = ApiClient(baseUrl: apiUrl, deviceId: () => store.deviceId);

    expect((await api.health())['status'], 'ok');

    // Onboarding → POST /devices/register
    final device = DeviceRepository(api, store);
    await store.setConsentAt(DateTime.now());
    await device.register(trackedPackages: ['com.zhiliaoapp.musically'], wakeMode: 'auto', sleepFixed: '23:30');
    await store.setOnboarded(true);
    final me = await device.load();
    expect(me.trackedPackages, ['com.zhiliaoapp.musically']);
    expect((await device.save(me.copyWith(trustedPackages: ['com.duolingo']))).trustedPackages, ['com.duolingo']);

    // GET /plan/today → day 1 of the baseline
    final plans = PlanRepository(api, store, platform);
    final plan = await plans.today();
    expect(plan.isBaseline, isTrue);
    expect(plan.baselineDay, 1);
    expect(plan.challenge, isNotNull);

    // GET /dashboard
    expect((await DashboardRepository(api).load()).days.last.focusScore, 100);

    // Tasks + Smart order
    final tasks = TasksRepository(api, store, platform);
    final a = Task.create(title: 'Report', durationMin: 60, priority: TaskPriority.high);
    final b = Task.create(title: 'Gym', durationMin: 45, priority: TaskPriority.low);
    await tasks.upsert(a);
    await tasks.upsert(b);
    await tasks.upsert(b.copyWith(done: true));
    final order = await tasks.smartOrder(tasks: [b, a], wakeTime: '07:30', sleepTime: '23:30');
    expect(order.schedule.first.taskId, a.id);
    expect(order.schedule.first.startTime, '08:00');

    // Challenge done → /sync, history from the server
    final ch = ChallengesRepository(api);
    await ch.setDone(true);
    expect((await plans.today()).challenge!.done, isTrue);
    expect((await ch.history()).first.challenge.done, isTrue);
  }, skip: apiUrl.isEmpty ? 'Set --dart-define=API_URL=… to run against a live backend' : false);
}
