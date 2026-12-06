import '../../features/challenges/data/challenges_repository.dart';
import '../../features/dashboard/data/dashboard_repository.dart';
import '../../features/lock/data/lock_repository.dart';
import '../../features/plan/data/plan_repository.dart';
import '../../features/settings/data/device_repository.dart';
import '../../features/survey/data/survey_repository.dart';
import '../../features/tasks/data/tasks_repository.dart';
import '../network/api_client.dart';
import '../network/connection_repository.dart';
import '../platform/platform_service.dart';
import '../storage/local_store.dart';

class AppServices {
  AppServices._(this.store, this.platform, ApiClient api)
      : device = DeviceRepository(api, store),
        plan = PlanRepository(api, store, platform),
        dashboard = DashboardRepository(api),
        tasks = TasksRepository(api, store, platform),
        challenges = ChallengesRepository(api),
        survey = SurveyRepository(store, api),
        lock = LockRepository(store),
        connection = ConnectionRepository(api);

  final LocalStore store;
  final PlatformService platform;
  final DeviceRepository device;
  final PlanRepository plan;
  final DashboardRepository dashboard;
  final TasksRepository tasks;
  final ChallengesRepository challenges;
  final SurveyRepository survey;
  final LockRepository lock;
  final ConnectionRepository connection;

  String appName(String package) => platform.appName(package);

  Future<void> pushNativeConfig([DeviceSettings? s]) async {
    final d = s ?? device.current;
    await platform.configure(
      apiUrl: d.apiUrl,
      deviceId: store.deviceId,
      tracked: d.limitedPackages.where((p) => !d.trustedPackages.contains(p)).toList(),
      wakeFixed: d.wakeMode == 'fixed' ? d.wakeFixed : null,
      paused: d.trackingPaused,
    );
  }

  Future<void> startNative() async {
    if (!store.onboarded) return;
    await pushNativeConfig();
    await platform.startTracking();
    await platform.setTasks((await tasks.today()).length);
    platform.syncNow().ignore();
  }

  static Future<AppServices> create() async {
    final store = await LocalStore.open();
    final platform = PlatformService();
    await platform.installedApps(); // names + games cache
    final saved = store.getJson('device_settings');
    final apiUrl = saved is Map<String, dynamic> ? DeviceSettings.fromJson(saved).apiUrl : DeviceSettings().apiUrl;
    final services = AppServices._(store, platform, ApiClient(baseUrl: apiUrl, deviceId: () => store.deviceId));
    await services.device.load();
    return services;
  }
}
