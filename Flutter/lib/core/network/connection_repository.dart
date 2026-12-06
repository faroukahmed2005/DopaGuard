import 'api_client.dart';

/// Is the server reachable? (Smart order needs it.)
class ConnectionRepository {
  ConnectionRepository(this._api);

  final ApiClient _api;

  Future<bool> isServerOnline() async {
    try {
      return (await _api.health())['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }
}
