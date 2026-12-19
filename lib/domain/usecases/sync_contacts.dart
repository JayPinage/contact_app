import '../../sync/sync_manager.dart';

class SyncContacts {
  final SyncManager syncManager;

  const SyncContacts(this.syncManager);

  Future<void> call() {
    return syncManager.syncPendingOperations();
  }
}
