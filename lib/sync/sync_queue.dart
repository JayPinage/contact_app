import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../core/constants/api_constants.dart';
import '../core/database/app_database.dart';
import '../data/models/sync_operation_model.dart';
import '../domain/entities/sync_operation.dart';

abstract class SyncQueue {
  Future<void> enqueueCreate({
    required String contactLocalId,
    required Map<String, dynamic> payload,
  });

  Future<void> enqueueUpdate({
    required String contactLocalId,
    int? contactRemoteId,
    required Map<String, dynamic> payload,
  });

  /// Returns `true` if the contact only existed locally (unsynced create)
  /// and was removed from the queue without needing a remote delete.
  Future<bool> enqueueDelete({
    required String contactLocalId,
    int? contactRemoteId,
  });

  Future<List<SyncOperationModel>> getReadyOperations();
  Future<List<SyncOperationModel>> getAllOperations();
  Future<void> markCompleted(int operationId);
  Future<void> markFailedAttempt({
    required SyncOperationModel operation,
    required String errorMessage,
    required int nextRetryAt,
    required bool permanentlyFailed,
  });
  Future<void> resetFailedOperations();
}

class SyncQueueImpl implements SyncQueue {
  final AppDatabase _appDatabase;

  SyncQueueImpl(this._appDatabase);

  @override
  Future<void> enqueueCreate({
    required String contactLocalId,
    required Map<String, dynamic> payload,
  }) async {
    final db = await _appDatabase.database;
    final model = SyncOperationModel(
      contactLocalId: contactLocalId,
      operationType: SyncOperationType.create,
      payload: payload,
      status: SyncQueueStatus.pending,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await db.insert(AppDatabase.syncQueueTable, model.toDbMap());
  }

  @override
  Future<void> enqueueUpdate({
    required String contactLocalId,
    int? contactRemoteId,
    required Map<String, dynamic> payload,
  }) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      // Handle create-then-edit: merge edits into the pending create payload.
      final existingCreates = await txn.query(
        AppDatabase.syncQueueTable,
        where: 'contact_local_id = ? AND operation_type = ?',
        whereArgs: [contactLocalId, SyncOperationType.create.name],
        limit: 1,
      );

      if (existingCreates.isNotEmpty) {
        final existingId = existingCreates.first['id'] as int;
        await txn.update(
          AppDatabase.syncQueueTable,
          {
            'payload': jsonEncode(payload),
            'status': SyncQueueStatus.pending.name,
            'retry_count': 0,
            'next_retry_at': 0,
            'last_error': null,
          },
          where: 'id = ?',
          whereArgs: [existingId],
        );
        return;
      }

      // Coalesce multiple consecutive updates into a single latest update.
      final existingUpdates = await txn.query(
        AppDatabase.syncQueueTable,
        where: 'contact_local_id = ? AND operation_type = ?',
        whereArgs: [contactLocalId, SyncOperationType.update.name],
        limit: 1,
      );

      if (existingUpdates.isNotEmpty) {
        final existingId = existingUpdates.first['id'] as int;
        await txn.update(
          AppDatabase.syncQueueTable,
          {
            'contact_remote_id': contactRemoteId,
            'payload': jsonEncode(payload),
            'status': SyncQueueStatus.pending.name,
            'retry_count': 0,
            'next_retry_at': 0,
            'last_error': null,
          },
          where: 'id = ?',
          whereArgs: [existingId],
        );
        return;
      }

      final model = SyncOperationModel(
        contactLocalId: contactLocalId,
        contactRemoteId: contactRemoteId,
        operationType: SyncOperationType.update,
        payload: payload,
        status: SyncQueueStatus.pending,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      await txn.insert(AppDatabase.syncQueueTable, model.toDbMap());
    });
  }

  @override
  Future<bool> enqueueDelete({
    required String contactLocalId,
    int? contactRemoteId,
  }) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      // Handle create-then-delete: if never synced, cancel the create and skip remote delete.
      final existingCreates = await txn.query(
        AppDatabase.syncQueueTable,
        where: 'contact_local_id = ? AND operation_type = ?',
        whereArgs: [contactLocalId, SyncOperationType.create.name],
        limit: 1,
      );

      await txn.delete(
        AppDatabase.syncQueueTable,
        where: 'contact_local_id = ?',
        whereArgs: [contactLocalId],
      );

      if (existingCreates.isNotEmpty || contactRemoteId == null) {
        return true;
      }

      // Handle edit-then-delete: previous updates were removed above; enqueue delete.
      final model = SyncOperationModel(
        contactLocalId: contactLocalId,
        contactRemoteId: contactRemoteId,
        operationType: SyncOperationType.delete,
        status: SyncQueueStatus.pending,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      await txn.insert(AppDatabase.syncQueueTable, model.toDbMap());
      return false;
    });
  }

  @override
  Future<List<SyncOperationModel>> getReadyOperations() async {
    final db = await _appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final maps = await db.query(
      AppDatabase.syncQueueTable,
      where: 'status = ? AND next_retry_at <= ? AND retry_count < ?',
      whereArgs: [
        SyncQueueStatus.pending.name,
        now,
        ApiConstants.maxSyncRetries,
      ],
      orderBy: 'created_at ASC, id ASC',
    );
    return maps.map(SyncOperationModel.fromDbMap).toList();
  }

  @override
  Future<List<SyncOperationModel>> getAllOperations() async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      AppDatabase.syncQueueTable,
      orderBy: 'created_at ASC, id ASC',
    );
    return maps.map(SyncOperationModel.fromDbMap).toList();
  }

  @override
  Future<void> markCompleted(int operationId) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.syncQueueTable,
      where: 'id = ?',
      whereArgs: [operationId],
    );
  }

  @override
  Future<void> markFailedAttempt({
    required SyncOperationModel operation,
    required String errorMessage,
    required int nextRetryAt,
    required bool permanentlyFailed,
  }) async {
    if (operation.id == null) return;
    final db = await _appDatabase.database;
    await db.update(
      AppDatabase.syncQueueTable,
      {
        'retry_count': operation.retryCount + 1,
        'next_retry_at': nextRetryAt,
        'last_error': errorMessage,
        'status': permanentlyFailed
            ? SyncQueueStatus.failed.name
            : SyncQueueStatus.pending.name,
      },
      where: 'id = ?',
      whereArgs: [operation.id],
    );
  }

  @override
  Future<void> resetFailedOperations() async {
    final db = await _appDatabase.database;
    await db.update(
      AppDatabase.syncQueueTable,
      {
        'status': SyncQueueStatus.pending.name,
        'retry_count': 0,
        'next_retry_at': 0,
        'last_error': null,
      },
      where: 'status = ?',
      whereArgs: [SyncQueueStatus.failed.name],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
