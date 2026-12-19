import 'dart:async';

import 'package:assisgnment/core/network/network_info.dart';
import 'package:assisgnment/domain/entities/contact.dart';
import 'package:assisgnment/domain/repositories/contact_repository.dart';
import 'package:assisgnment/domain/usecases/create_contact.dart';
import 'package:assisgnment/domain/usecases/delete_contact.dart';
import 'package:assisgnment/domain/usecases/get_contacts.dart';
import 'package:assisgnment/domain/usecases/search_contacts.dart';
import 'package:assisgnment/domain/usecases/sync_contacts.dart';
import 'package:assisgnment/domain/usecases/update_contact.dart';
import 'package:assisgnment/presentation/bloc/contacts_bloc.dart';
import 'package:assisgnment/presentation/bloc/contacts_event.dart';
import 'package:assisgnment/presentation/bloc/contacts_state.dart';
import 'package:assisgnment/sync/sync_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetContacts extends Mock implements GetContacts {}

class MockSearchContacts extends Mock implements SearchContacts {}

class MockCreateContact extends Mock implements CreateContact {}

class MockUpdateContact extends Mock implements UpdateContact {}

class MockDeleteContact extends Mock implements DeleteContact {}

class MockSyncContacts extends Mock implements SyncContacts {}

class MockContactRepository extends Mock implements ContactRepository {}

class MockSyncManager extends Mock implements SyncManager {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late MockGetContacts getContacts;
  late MockSearchContacts searchContacts;
  late MockCreateContact createContact;
  late MockUpdateContact updateContact;
  late MockDeleteContact deleteContact;
  late MockSyncContacts syncContacts;
  late MockContactRepository repository;
  late MockSyncManager syncManager;
  late MockNetworkInfo networkInfo;
  late StreamController<bool> connectivityController;
  late StreamController<void> syncController;
  late ContactsBloc bloc;

  final sampleContact = Contact(
    localId: 'remote_1',
    remoteId: 1,
    firstName: 'Emily',
    lastName: 'Johnson',
    email: 'emily@example.com',
    phone: '+1 555-0101',
    updatedAt: DateTime(2026),
  );

  setUp(() {
    getContacts = MockGetContacts();
    searchContacts = MockSearchContacts();
    createContact = MockCreateContact();
    updateContact = MockUpdateContact();
    deleteContact = MockDeleteContact();
    syncContacts = MockSyncContacts();
    repository = MockContactRepository();
    syncManager = MockSyncManager();
    networkInfo = MockNetworkInfo();

    connectivityController = StreamController<bool>.broadcast();
    syncController = StreamController<void>.broadcast();

    when(() => networkInfo.isConnected).thenAnswer((_) async => true);
    when(() => networkInfo.onConnectivityChanged)
        .thenAnswer((_) => connectivityController.stream);
    when(() => syncManager.onSyncCompleted)
        .thenAnswer((_) => syncController.stream);
    when(() => repository.getPendingSyncCount()).thenAnswer((_) async => 0);

    bloc = ContactsBloc(
      getContacts: getContacts,
      searchContacts: searchContacts,
      createContact: createContact,
      updateContact: updateContact,
      deleteContact: deleteContact,
      syncContacts: syncContacts,
      repository: repository,
      syncManager: syncManager,
      networkInfo: networkInfo,
    );
  });

  tearDown(() async {
    await bloc.close();
    await connectivityController.close();
    await syncController.close();
  });

  test('LoadContacts emits loaded state with contacts', () async {
    when(
      () => getContacts(
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer(
      (_) async => PaginatedContactsResult(
        contacts: [sampleContact],
        hasMore: true,
        totalCount: 20,
      ),
    );

    bloc.add(const LoadContacts());

    await expectLater(
      bloc.stream,
      emitsThrough(
        isA<ContactsState>()
            .having((s) => s.status, 'status', ContactsStatus.loaded)
            .having((s) => s.contacts, 'contacts', [sampleContact])
            .having((s) => s.hasMore, 'hasMore', true),
      ),
    );
  });

  test('SearchQueryChanged debounces and emits search results', () async {
    when(() => searchContacts('Emily'))
        .thenAnswer((_) async => [sampleContact]);

    bloc.add(const SearchQueryChanged('Emily'));

    await expectLater(
      bloc.stream,
      emitsThrough(
        isA<ContactsState>()
            .having((s) => s.searchQuery, 'searchQuery', 'Emily')
            .having((s) => s.contacts, 'contacts', [sampleContact]),
      ),
    );
  });
}
