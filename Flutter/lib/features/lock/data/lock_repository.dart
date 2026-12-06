import 'package:uuid/uuid.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/utils/format.dart';

enum LockReason { morningLock, limitReached, gamingCapReached }

/// Phone-side lock counters (bypass count, lock events) — they must work offline.
/// Lock events go up with `/sync` (`lock_events`).
class LockRepository {
  LockRepository(this._store);

  final LocalStore _store;

  String get _bypassKey => 'bypass_${apiDate(DateTime.now())}';

  int bypassUsedToday() => int.tryParse(_store.getString(_bypassKey) ?? '') ?? 0;

  Future<void> logEvent({required String package, required LockReason reason, required String action}) async {
    final events = [...?(_store.getJson('lock_events_queue') as List?)];
    events.add({
      'id': const Uuid().v4(),
      'ts': DateTime.now().toIso8601String(),
      'package': package,
      'reason': switch (reason) {
        LockReason.morningLock => 'morning_lock',
        LockReason.limitReached => 'limit_reached',
        LockReason.gamingCapReached => 'gaming_cap_reached',
      },
      'action': action,
    });
    await _store.setJson('lock_events_queue', events);
    if (action == 'bypass_used') {
      await _store.setString(_bypassKey, '${bypassUsedToday() + 1}');
    }
  }

  Future<void> resetToday() => _store.remove(_bypassKey);
}
