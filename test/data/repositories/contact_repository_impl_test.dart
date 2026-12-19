import 'package:assisgnment/core/network/network_info.dart';
import 'package:assisgnment/data/datasources/contact_local_datasource.dart';
import 'package:assisgnment/data/datasources/contact_remote_datasource.dart';
import 'package:assisgnment/data/models/contact_model.dart';
import 'package:assisgnment/data/repositories/contact_repository_impl.dart';
import 'package:assisgnment/domain/entities/contact.dart';
import 'package:assisgnment/sync/sync_manager.dart';
import 'package:assisgnment/sync/sync_queue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLocalDataSource extends Mock implements ContactLocalDataSource {}

class MockRemoteDataSource extends Mock implements ContactRemoteDataSource {}

class MockSyncQueue extends Mock implements SyncQueue {}

class MockSyncManager extends Mock implements SyncManager {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late MockLocalDataSource localDataSource;
  late MockRemoteDataSource remoteDataSource;
  late MockSyncQueue syncQueue;
  late MockSyncManager syncManager;
  late MockNetworkInfo networkInfo;
  late ContactRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(
      ContactModel(
        localId: 'fallback',
        firstName: 'A',
        lastName: 'B',
        email: 'a@b.com',
        phone: '1234567',
        updatedAt: DateTime(2026),
      ),
    );
  });

  setUp(() {
    localDataSource = MockLocalDataSource();
    remoteDataSource = MockRemoteDataSource();
    syncQueue = MockSyncQueue();
    syncManager = MockSyncManager();
    networkInfo = MockNetworkInfo();

    repository = ContactRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      syncQueue: syncQueue,
      syncManager: syncManager,
      networkInfo: networkInfo,
    );

    when(() => syncManager.syncPendingOperations()).thenAnswer((_) async {});
  });

  test('createContact writes to SQLite first and enqueues create operation',
      () async {
    when(() => localDataSource.upsertContact(any())).thenAnswer((_) async {});
    when(
      () => syncQueue.enqueueCreate(
        contactLocalId: any(named: 'contactLocalId'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});

    final created = await repository.createContact(
      firstName: 'Grace',
      lastName: 'Hopper',
      email: 'grace@example.com',
      phone: '5551234567',
    );

    expect(created.syncStatus, SyncStatus.pending);
    expect(created.firstName, 'Grace');
    verify(() => localDataSource.upsertContact(any())).called(1);
    verify(
      () => syncQueue.enqueueCreate(
        contactLocalId: created.localId,
        payload: any(named: 'payload'),
      ),
    ).called(1);
  });

  test('getContacts reads from SQLite when offline without calling remote',
      () async {
    final cached = [
      ContactModel(
        localId: 'remote_1',
        remoteId: 1,
        firstName: 'Emily',
        lastName: 'Johnson',
        email: 'emily@example.com',
        phone: '1234567',
        updatedAt: DateTime(2026),
      ),
    ];

    when(() => networkInfo.isConnected).thenAnswer((_) async => false);
    when(() => localDataSource.getContactsCount()).thenAnswer((_) async => 1);
    when(() => localDataSource.getContacts(limit: 20, skip: 0))
        .thenAnswer((_) async => cached);

    final result = await repository.getContacts(limit: 20, skip: 0);

    expect(result.contacts, cached);
    expect(result.hasMore, false);
    verifyNever(
      () => remoteDataSource.fetchContacts(
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    );
  });
}
