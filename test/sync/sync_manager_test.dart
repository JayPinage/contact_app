import 'dart:async';

import 'package:assisgnment/core/constants/api_constants.dart';
import 'package:assisgnment/core/network/network_info.dart';
import 'package:assisgnment/data/datasources/contact_local_datasource.dart';
import 'package:assisgnment/data/datasources/contact_remote_datasource.dart';
import 'package:assisgnment/data/models/contact_model.dart';
import 'package:assisgnment/data/models/sync_operation_model.dart';
import 'package:assisgnment/domain/entities/contact.dart';
import 'package:assisgnment/domain/entities/sync_operation.dart';
import 'package:assisgnment/sync/sync_manager.dart';
import 'package:assisgnment/sync/sync_queue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSyncQueue extends Mock implements SyncQueue {}

class MockLocalDataSource extends Mock implements ContactLocalDataSource {}

class MockRemoteDataSource extends Mock implements ContactRemoteDataSource {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late MockSyncQueue syncQueue;
  late MockLocalDataSource localDataSource;
  late MockRemoteDataSource remoteDataSource;
  late MockNetworkInfo networkInfo;
  late StreamController<bool> connectivityController;
  late SyncManager syncManager;

  setUpAll(() {
    registerFallbackValue(SyncStatus.synced);
    registerFallbackValue(
      const SyncOperationModel(
        id: 1,
        contactLocalId: 'local_1',
        operationType: SyncOperationType.create,
        createdAt: 0,
      ),
    );
  });

  setUp(() {
    syncQueue = MockSyncQueue();
    localDataSource = MockLocalDataSource();
    remoteDataSource = MockRemoteDataSource();
    networkInfo = MockNetworkInfo();
    connectivityController = StreamController<bool>.broadcast();

    when(() => networkInfo.onConnectivityChanged)
        .thenAnswer((_) => connectivityController.stream);

    syncManager = SyncManager(
      syncQueue: syncQueue,
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      networkInfo: networkInfo,
    );
  });

  tearDown(() {
    syncManager.dispose();
    connectivityController.close();
  });

  test('syncPendingOperations processes create and marks contact synced',
      () async {
    const op = SyncOperationModel(
      id: 10,
      contactLocalId: 'local_10',
      operationType: SyncOperationType.create,
      payload: {'firstName': 'Alan', 'lastName': 'Turing'},
      createdAt: 1000,
    );

    when(() => networkInfo.isConnected).thenAnswer((_) async => true);
    when(() => syncQueue.getReadyOperations()).thenAnswer((_) async => [op]);
    when(() => remoteDataSource.createContact(any())).thenAnswer(
      (_) async => ContactModel(
        localId: 'remote_209',
        remoteId: 209,
        firstName: 'Alan',
        lastName: 'Turing',
        email: 'alan@example.com',
        phone: '1234567',
        updatedAt: DateTime(2026),
      ),
    );
    when(
      () => localDataSource.updateSyncStatus(
        localId: 'local_10',
        status: SyncStatus.synced,
        remoteId: 209,
      ),
    ).thenAnswer((_) async {});
    when(() => syncQueue.markCompleted(10)).thenAnswer((_) async {});

    await syncManager.syncPendingOperations();

    verify(
      () => localDataSource.updateSyncStatus(
        localId: 'local_10',
        status: SyncStatus.synced,
        remoteId: 209,
      ),
    ).called(1);
    verify(() => syncQueue.markCompleted(10)).called(1);
  });

  test('marks operation permanently failed when max retries reached', () async {
    const op = SyncOperationModel(
      id: 11,
      contactLocalId: 'local_11',
      contactRemoteId: 1,
      operationType: SyncOperationType.update,
      payload: {'firstName': 'Fail'},
      retryCount: ApiConstants.maxSyncRetries - 1,
      createdAt: 1000,
    );

    when(() => networkInfo.isConnected).thenAnswer((_) async => true);
    when(() => syncQueue.getReadyOperations()).thenAnswer((_) async => [op]);
    when(() => remoteDataSource.updateContact(1, any()))
        .thenThrow(Exception('Server error'));
    when(
      () => syncQueue.markFailedAttempt(
        operation: op,
        errorMessage: any(named: 'errorMessage'),
        nextRetryAt: any(named: 'nextRetryAt'),
        permanentlyFailed: true,
      ),
    ).thenAnswer((_) async {});
    when(
      () => localDataSource.updateSyncStatus(
        localId: 'local_11',
        status: SyncStatus.failed,
      ),
    ).thenAnswer((_) async {});

    await syncManager.syncPendingOperations();

    verify(
      () => localDataSource.updateSyncStatus(
        localId: 'local_11',
        status: SyncStatus.failed,
      ),
    ).called(1);
  });
}
