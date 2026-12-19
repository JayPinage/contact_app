import '../../core/network/network_info.dart';
import '../../domain/entities/contact.dart';
import '../../domain/repositories/contact_repository.dart';
import '../../sync/sync_manager.dart';
import '../../sync/sync_queue.dart';
import '../datasources/contact_local_datasource.dart';
import '../datasources/contact_remote_datasource.dart';
import '../models/contact_model.dart';

class ContactRepositoryImpl implements ContactRepository {
  final ContactLocalDataSource _localDataSource;
  final ContactRemoteDataSource _remoteDataSource;
  final SyncQueue _syncQueue;
  final SyncManager _syncManager;
  final NetworkInfo _networkInfo;

  int? _remoteTotal;

  ContactRepositoryImpl({
    required this._localDataSource,
    required this._remoteDataSource,
    required this._syncQueue,
    required this._syncManager,
    required this._networkInfo,
  });

  @override
  Future<PaginatedContactsResult> getContacts({
    required int limit,
    required int skip,
    bool forceRefresh = false,
  }) async {
    final connected = await _networkInfo.isConnected;
    final localCountBefore = await _localDataSource.getContactsCount();

    if (connected && (forceRefresh || skip >= localCountBefore)) {
      try {
        final remotePage = await _remoteDataSource.fetchContacts(
          limit: limit,
          skip: skip,
        );
        _remoteTotal = remotePage.total;
        await _localDataSource.upsertContactsFromRemote(remotePage.contacts);
      } catch (_) {
        // Fall back to SQLite when remote fetch fails.
      }
    }

    final localContacts = await _localDataSource.getContacts(
      limit: limit,
      skip: skip,
    );
    final totalLocalCount = await _localDataSource.getContactsCount();
    final effectiveTotal = _remoteTotal != null && _remoteTotal! > totalLocalCount
        ? _remoteTotal!
        : totalLocalCount;
    final hasMore = (skip + localContacts.length) < effectiveTotal;

    return PaginatedContactsResult(
      contacts: localContacts,
      hasMore: hasMore,
      totalCount: effectiveTotal,
    );
  }

  @override
  Future<List<Contact>> searchContacts(String query) {
    return _localDataSource.searchContacts(query);
  }

  @override
  Future<Contact?> getContactById(String localId) {
    return _localDataSource.getContactById(localId);
  }

  @override
  Future<Contact> createContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    String? company,
    String? jobTitle,
    String? address,
  }) async {
    final now = DateTime.now();
    final contact = ContactModel(
      localId: 'local_${now.microsecondsSinceEpoch}',
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      company: company?.trim(),
      jobTitle: jobTitle?.trim(),
      address: address?.trim(),
      syncStatus: SyncStatus.pending,
      updatedAt: now,
    );

    await _localDataSource.upsertContact(contact);
    await _syncQueue.enqueueCreate(
      contactLocalId: contact.localId,
      payload: contact.toRemoteJson(),
    );

    // Trigger background sync if online without blocking local-first return.
    _syncManager.syncPendingOperations();

    return contact;
  }

  @override
  Future<Contact> updateContact(Contact contact) async {
    final updated = ContactModel.fromEntity(
      contact.copyWith(
        syncStatus: SyncStatus.pending,
        updatedAt: DateTime.now(),
      ),
    );

    await _localDataSource.upsertContact(updated);
    await _syncQueue.enqueueUpdate(
      contactLocalId: updated.localId,
      contactRemoteId: updated.remoteId,
      payload: updated.toRemoteJson(),
    );

    _syncManager.syncPendingOperations();

    return updated;
  }

  @override
  Future<void> deleteContact(String localId) async {
    final existing = await _localDataSource.getContactById(localId);
    final removedLocallyOnly = await _syncQueue.enqueueDelete(
      contactLocalId: localId,
      contactRemoteId: existing?.remoteId,
    );

    if (removedLocallyOnly) {
      await _localDataSource.hardDeleteContact(localId);
    } else {
      await _localDataSource.softDeleteContact(localId);
      _syncManager.syncPendingOperations();
    }
  }

  @override
  Future<int> getPendingSyncCount() {
    return _localDataSource.getPendingSyncCount();
  }
}
