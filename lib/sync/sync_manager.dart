import 'dart:async';
import 'dart:math';

import '../core/constants/api_constants.dart';
import '../core/network/network_info.dart';
import '../data/datasources/contact_local_datasource.dart';
import '../data/datasources/contact_remote_datasource.dart';
import '../data/models/sync_operation_model.dart';
import '../domain/entities/contact.dart';
import '../domain/entities/sync_operation.dart';
import 'sync_queue.dart';

class SyncManager {
  final SyncQueue _syncQueue;
  final ContactLocalDataSource _localDataSource;
  final ContactRemoteDataSource _remoteDataSource;
  final NetworkInfo _networkInfo;

  final StreamController<void> _syncCompletedController =
      StreamController<void>.broadcast();
  StreamSubscription<bool>? _connectivitySubscription;
  bool _isSyncing = false;

  SyncManager({
    required this._syncQueue,
    required this._localDataSource,
    required this._remoteDataSource,
    required this._networkInfo,
  });

  Stream<void> get onSyncCompleted => _syncCompletedController.stream;

  void startListening() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = _networkInfo.onConnectivityChanged.listen(
      (isConnected) {
        if (isConnected) {
          syncPendingOperations();
        }
      },
    );
  }

  Future<void> retryFailedOperations() async {
    await _syncQueue.resetFailedOperations();
    await syncPendingOperations();
  }

  Future<void> syncPendingOperations() async {
    if (_isSyncing) return;
    final connected = await _networkInfo.isConnected;
    if (!connected) return;

    _isSyncing = true;
    var didProcessAny = false;

    try {
      final operations = await _syncQueue.getReadyOperations();
      for (final operation in operations) {
        final stillConnected = await _networkInfo.isConnected;
        if (!stillConnected) break;

        try {
          await _processOperation(operation);
          if (operation.id != null) {
            await _syncQueue.markCompleted(operation.id!);
          }
          didProcessAny = true;
        } catch (e) {
          final nextRetryCount = operation.retryCount + 1;
          final permanentlyFailed =
              nextRetryCount >= ApiConstants.maxSyncRetries;
          final backoffSeconds = min(60, pow(2, nextRetryCount).toInt());
          final nextRetryAt = DateTime.now()
              .add(Duration(seconds: backoffSeconds))
              .millisecondsSinceEpoch;

          await _syncQueue.markFailedAttempt(
            operation: operation,
            errorMessage: e.toString(),
            nextRetryAt: nextRetryAt,
            permanentlyFailed: permanentlyFailed,
          );

          await _localDataSource.updateSyncStatus(
            localId: operation.contactLocalId,
            status: permanentlyFailed ? SyncStatus.failed : SyncStatus.pending,
          );
          didProcessAny = true;
        }
      }
    } finally {
      _isSyncing = false;
      if (didProcessAny && !_syncCompletedController.isClosed) {
        _syncCompletedController.add(null);
      }
    }
  }

  Future<void> _processOperation(SyncOperationModel operation) async {
    switch (operation.operationType) {
      case SyncOperationType.create:
        final created = await _remoteDataSource.createContact(
          operation.payload ?? const <String, dynamic>{},
        );
        await _localDataSource.updateSyncStatus(
          localId: operation.contactLocalId,
          status: SyncStatus.synced,
          remoteId: created.remoteId,
        );
        break;

      case SyncOperationType.update:
        if (operation.contactRemoteId != null) {
          await _remoteDataSource.updateContact(
            operation.contactRemoteId!,
            operation.payload ?? const <String, dynamic>{},
          );
        }
        await _localDataSource.updateSyncStatus(
          localId: operation.contactLocalId,
          status: SyncStatus.synced,
        );
        break;

      case SyncOperationType.delete:
        if (operation.contactRemoteId != null) {
          await _remoteDataSource.deleteContact(operation.contactRemoteId!);
        }
        await _localDataSource.hardDeleteContact(operation.contactLocalId);
        break;
    }
  }

  void dispose() {
    _connectivitySubscription?.cancel();
    _syncCompletedController.close();
  }
}
