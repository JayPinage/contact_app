import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../domain/entities/contact.dart';
import '../models/contact_model.dart';

abstract class ContactLocalDataSource {
  Future<List<ContactModel>> getContacts({required int limit, required int skip});
  Future<int> getContactsCount();
  Future<List<ContactModel>> searchContacts(String query);
  Future<ContactModel?> getContactById(String localId);
  Future<void> upsertContact(ContactModel contact);
  Future<void> upsertContactsFromRemote(List<ContactModel> contacts);
  Future<void> updateSyncStatus({
    required String localId,
    required SyncStatus status,
    int? remoteId,
  });
  Future<void> softDeleteContact(String localId);
  Future<void> hardDeleteContact(String localId);
  Future<int> getPendingSyncCount();
}

class ContactLocalDataSourceImpl implements ContactLocalDataSource {
  final AppDatabase _appDatabase;

  ContactLocalDataSourceImpl(this._appDatabase);

  @override
  Future<List<ContactModel>> getContacts({
    required int limit,
    required int skip,
  }) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      AppDatabase.contactsTable,
      where: 'is_deleted = 0',
      orderBy: 'first_name COLLATE NOCASE ASC, last_name COLLATE NOCASE ASC',
      limit: limit,
      offset: skip,
    );
    return maps.map(ContactModel.fromDbMap).toList();
  }

  @override
  Future<int> getContactsCount() async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${AppDatabase.contactsTable} WHERE is_deleted = 0',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  @override
  Future<List<ContactModel>> searchContacts(String query) async {
    final db = await _appDatabase.database;
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return getContacts(limit: 50, skip: 0);
    }
    final pattern = '%$trimmed%';
    final maps = await db.query(
      AppDatabase.contactsTable,
      where:
          "is_deleted = 0 AND (first_name LIKE ? OR last_name LIKE ? OR (first_name || ' ' || last_name) LIKE ? OR email LIKE ?)",
      whereArgs: [pattern, pattern, pattern, pattern],
      orderBy: 'first_name COLLATE NOCASE ASC, last_name COLLATE NOCASE ASC',
    );
    return maps.map(ContactModel.fromDbMap).toList();
  }

  @override
  Future<ContactModel?> getContactById(String localId) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      AppDatabase.contactsTable,
      where: 'local_id = ? AND is_deleted = 0',
      whereArgs: [localId],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return ContactModel.fromDbMap(maps.first);
  }

  @override
  Future<void> upsertContact(ContactModel contact) async {
    final db = await _appDatabase.database;
    await db.insert(
      AppDatabase.contactsTable,
      contact.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> upsertContactsFromRemote(List<ContactModel> contacts) async {
    if (contacts.isEmpty) return;
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      // Preserve local pending/failed edits or soft-deletes so remote refresh
      // never overwrites unsynced user changes.
      final unsyncedRows = await txn.query(
        AppDatabase.contactsTable,
        columns: ['local_id'],
        where: "sync_status != ? OR is_deleted = 1",
        whereArgs: [SyncStatus.synced.name],
      );
      final protectedIds = unsyncedRows
          .map((row) => row['local_id'] as String)
          .toSet();

      for (final contact in contacts) {
        if (!protectedIds.contains(contact.localId)) {
          await txn.insert(
            AppDatabase.contactsTable,
            contact.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  @override
  Future<void> updateSyncStatus({
    required String localId,
    required SyncStatus status,
    int? remoteId,
  }) async {
    final db = await _appDatabase.database;
    final values = <String, dynamic>{
      'sync_status': status.name,
    };
    if (remoteId != null) {
      values['remote_id'] = remoteId;
    }
    await db.update(
      AppDatabase.contactsTable,
      values,
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  @override
  Future<void> softDeleteContact(String localId) async {
    final db = await _appDatabase.database;
    await db.update(
      AppDatabase.contactsTable,
      {
        'is_deleted': 1,
        'sync_status': SyncStatus.pending.name,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  @override
  Future<void> hardDeleteContact(String localId) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.contactsTable,
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  @override
  Future<int> getPendingSyncCount() async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${AppDatabase.syncQueueTable}',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
