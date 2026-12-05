import 'package:ethan_sync/ethan_sync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sync_provider.g.dart';

@Riverpod(keepAlive: true)
class SyncNotifier() extends _$SyncNotifier {
  @override
  bool build() => false;

  Future<void> syncAllData() async {
    state = true;
    try {
      await ref.read(syncEnsureProvider).ensureConnected();
      if (!ref.mounted) return;
    } finally {
      if (ref.mounted) state = false;
    }
  }

  Future<void> forceSyncAllData() async {
    await syncAllData();
  }
}

@riverpod
bool connectivityStatus(Ref ref) => !ref.watch(isOfflineProvider);
