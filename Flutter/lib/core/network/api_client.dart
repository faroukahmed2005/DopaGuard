import 'package:dio/dio.dart';

/// Thin client for the FastAPI server endpoints (file 03).
/// Repositories turn these JSON maps into models; UI never touches this.
class ApiClient {
  ApiClient({required String baseUrl, required String? Function() deviceId})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Accept': 'application/json'},
        )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final id = deviceId();
      if (id != null) options.headers['X-Device-Id'] = id;
      handler.next(options);
    }));
  }

  final Dio _dio;

  set baseUrl(String url) => _dio.options.baseUrl = url;

  Future<Map<String, dynamic>> _get(String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get<Map<String, dynamic>>(path, queryParameters: query)).data ?? {};

  Future<Map<String, dynamic>> _send(String method, String path, [Object? body]) async =>
      (await _dio.request<Map<String, dynamic>>(path, data: body, options: Options(method: method))).data ?? {};

  // 1
  Future<Map<String, dynamic>> health() => _get('/health');
  // 2
  Future<Map<String, dynamic>> registerDevice(Map<String, dynamic> body) => _send('POST', '/devices/register', body);
  // 3
  Future<Map<String, dynamic>> getDevice() => _get('/devices/me');
  Future<Map<String, dynamic>> patchDevice(Map<String, dynamic> body) => _send('PATCH', '/devices/me', body);
  // 4
  Future<void> deleteDevice() => _dio.delete<void>('/devices/me');
  // 5
  Future<Map<String, dynamic>> planToday({required String date, String? wakeTs}) =>
      _get('/plan/today', {'date': date, 'wake_ts': ?wakeTs});
  // 6
  Future<Map<String, dynamic>> sync(Map<String, dynamic> body) => _send('POST', '/sync', body);
  // 7
  Future<Map<String, dynamic>> dashboard({int days = 7}) => _get('/dashboard', {'days': days});
  // 8
  Future<Map<String, dynamic>> tasks(String date) => _get('/tasks', {'date': date});
  Future<Map<String, dynamic>> createTask(Map<String, dynamic> body) => _send('POST', '/tasks', body);
  Future<Map<String, dynamic>> updateTask(String id, Map<String, dynamic> body) => _send('PATCH', '/tasks/$id', body);
  Future<void> deleteTask(String id) => _dio.delete<void>('/tasks/$id');
  // 9
  Future<Map<String, dynamic>> smartOrder(Map<String, dynamic> body) => _send('POST', '/tasks/smart-order', body);
  Future<Map<String, dynamic>> challengeHistory({int days = 7}) => _get('/challenges/history', {'days': days});
  // 10
  Future<Map<String, dynamic>> pendingSuggestions() => _get('/suggestions/pending');
}
