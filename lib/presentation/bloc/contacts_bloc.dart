import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/api_constants.dart';
import '../../core/network/network_info.dart';
import '../../domain/repositories/contact_repository.dart';
import '../../domain/usecases/create_contact.dart';
import '../../domain/usecases/delete_contact.dart';
import '../../domain/usecases/get_contacts.dart';
import '../../domain/usecases/search_contacts.dart';
import '../../domain/usecases/sync_contacts.dart';
import '../../domain/usecases/update_contact.dart';
import '../../sync/sync_manager.dart';
import 'contacts_event.dart';
import 'contacts_state.dart';

class ContactsBloc extends Bloc<ContactsEvent, ContactsState> {
  final GetContacts _getContacts;
  final SearchContacts _searchContacts;
  final CreateContact _createContact;
  final UpdateContact _updateContact;
  final DeleteContact _deleteContact;
  final SyncContacts _syncContacts;
  final ContactRepository _repository;
  final SyncManager _syncManager;
  final NetworkInfo _networkInfo;

  Timer? _searchDebounce;
  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<void>? _syncSubscription;

  ContactsBloc({
    required this._getContacts,
    required this._searchContacts,
    required this._createContact,
    required this._updateContact,
    required this._deleteContact,
    required this._syncContacts,
    required this._repository,
    required this._syncManager,
    required this._networkInfo,
  }) : super(const ContactsState()) {
    on<LoadContacts>(_onLoadContacts);
    on<LoadMoreContacts>(_onLoadMoreContacts);
    on<SearchQueryChanged>(_onSearchQueryChanged);
    on<SearchContactsSubmitted>(_onSearchContactsSubmitted);
    on<CreateContactRequested>(_onCreateContactRequested);
    on<UpdateContactRequested>(_onUpdateContactRequested);
    on<DeleteContactRequested>(_onDeleteContactRequested);
    on<SyncRequested>(_onSyncRequested);
    on<RetryFailedSyncRequested>(_onRetryFailedSyncRequested);
    on<ConnectivityChanged>(_onConnectivityChanged);
    on<SyncCompletedEvent>(_onSyncCompleted);
    on<ClearActionMessage>(_onClearActionMessage);

    _initListeners();
  }

  void _initListeners() {
    _networkInfo.isConnected.then((connected) {
      if (!isClosed) {
        add(ConnectivityChanged(connected));
      }
    });

    _connectivitySubscription = _networkInfo.onConnectivityChanged.listen(
      (connected) {
        if (!isClosed) {
          add(ConnectivityChanged(connected));
        }
      },
    );

    _syncSubscription = _syncManager.onSyncCompleted.listen((_) {
      if (!isClosed) {
        add(const SyncCompletedEvent());
      }
    });
  }

  Future<void> _onLoadContacts(
    LoadContacts event,
    Emitter<ContactsState> emit,
  ) async {
    if (state.contacts.isEmpty) {
      emit(state.copyWith(status: ContactsStatus.loading, clearError: true));
    }

    try {
      final result = await _getContacts(
        limit: ApiConstants.defaultPageSize,
        skip: 0,
        forceRefresh: event.forceRefresh,
      );
      final pendingCount = await _repository.getPendingSyncCount();
      emit(
        state.copyWith(
          status: ContactsStatus.loaded,
          contacts: result.contacts,
          hasMore: result.hasMore,
          pendingSyncCount: pendingCount,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: state.contacts.isEmpty
              ? ContactsStatus.error
              : ContactsStatus.loaded,
          errorMessage: 'Failed to load contacts: $e',
        ),
      );
    }
  }

  Future<void> _onLoadMoreContacts(
    LoadMoreContacts event,
    Emitter<ContactsState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore || state.isSearching) return;

    emit(state.copyWith(isLoadingMore: true));
    try {
      final result = await _getContacts(
        limit: ApiConstants.defaultPageSize,
        skip: state.contacts.length,
      );
      final updatedList = [...state.contacts, ...result.contacts];
      emit(
        state.copyWith(
          contacts: updatedList,
          hasMore: result.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingMore: false,
          actionMessage: 'Could not load more contacts.',
        ),
      );
    }
  }

  void _onSearchQueryChanged(
    SearchQueryChanged event,
    Emitter<ContactsState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
    _searchDebounce?.cancel();
    _searchDebounce = Timer(ApiConstants.searchDebounceDuration, () {
      if (!isClosed) {
        add(SearchContactsSubmitted(event.query));
      }
    });
  }

  Future<void> _onSearchContactsSubmitted(
    SearchContactsSubmitted event,
    Emitter<ContactsState> emit,
  ) async {
    final trimmed = event.query.trim();
    if (trimmed.isEmpty) {
      add(const LoadContacts());
      return;
    }

    try {
      final results = await _searchContacts(trimmed);
      emit(
        state.copyWith(
          status: ContactsStatus.loaded,
          contacts: results,
          hasMore: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ContactsStatus.error,
          errorMessage: 'Search failed: $e',
        ),
      );
    }
  }

  Future<void> _onCreateContactRequested(
    CreateContactRequested event,
    Emitter<ContactsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _createContact(
        firstName: event.firstName,
        lastName: event.lastName,
        email: event.email,
        phone: event.phone,
        company: event.company,
        jobTitle: event.jobTitle,
        address: event.address,
      );
      await _refreshCurrentView(emit);
      emit(
        state.copyWith(
          isSubmitting: false,
          actionMessage: state.isOnline
              ? 'Contact created.'
              : 'Contact saved offline and queued for sync.',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          actionMessage: 'Failed to create contact: $e',
        ),
      );
    }
  }

  Future<void> _onUpdateContactRequested(
    UpdateContactRequested event,
    Emitter<ContactsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _updateContact(event.contact);
      await _refreshCurrentView(emit);
      emit(
        state.copyWith(
          isSubmitting: false,
          actionMessage: state.isOnline
              ? 'Contact updated.'
              : 'Changes saved offline and queued for sync.',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          actionMessage: 'Failed to update contact: $e',
        ),
      );
    }
  }

  Future<void> _onDeleteContactRequested(
    DeleteContactRequested event,
    Emitter<ContactsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _deleteContact(event.localId);
      await _refreshCurrentView(emit);
      emit(
        state.copyWith(
          isSubmitting: false,
          actionMessage: state.isOnline
              ? 'Contact deleted.'
              : 'Contact deleted locally and queued for sync.',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          actionMessage: 'Failed to delete contact: $e',
        ),
      );
    }
  }

  Future<void> _onSyncRequested(
    SyncRequested event,
    Emitter<ContactsState> emit,
  ) async {
    if (!state.isOnline) {
      emit(state.copyWith(actionMessage: 'Cannot sync while offline.'));
      return;
    }

    emit(state.copyWith(isSyncing: true));
    try {
      await _syncContacts();
      await _refreshCurrentView(emit);
      emit(state.copyWith(isSyncing: false));
    } catch (_) {
      emit(
        state.copyWith(
          isSyncing: false,
          actionMessage: 'Sync encountered an error.',
        ),
      );
    }
  }

  Future<void> _onRetryFailedSyncRequested(
    RetryFailedSyncRequested event,
    Emitter<ContactsState> emit,
  ) async {
    emit(state.copyWith(isSyncing: true));
    try {
      await _syncManager.retryFailedOperations();
      await _refreshCurrentView(emit);
      emit(state.copyWith(isSyncing: false));
    } catch (_) {
      emit(
        state.copyWith(
          isSyncing: false,
          actionMessage: 'Retry failed.',
        ),
      );
    }
  }

  void _onConnectivityChanged(
    ConnectivityChanged event,
    Emitter<ContactsState> emit,
  ) {
    emit(state.copyWith(isOnline: event.isOnline));
  }

  Future<void> _onSyncCompleted(
    SyncCompletedEvent event,
    Emitter<ContactsState> emit,
  ) async {
    await _refreshCurrentView(emit);
  }

  void _onClearActionMessage(
    ClearActionMessage event,
    Emitter<ContactsState> emit,
  ) {
    emit(state.copyWith(clearActionMessage: true));
  }

  Future<void> _refreshCurrentView(Emitter<ContactsState> emit) async {
    final pendingCount = await _repository.getPendingSyncCount();
    if (state.isSearching) {
      final results = await _searchContacts(state.searchQuery);
      emit(
        state.copyWith(
          status: ContactsStatus.loaded,
          contacts: results,
          hasMore: false,
          pendingSyncCount: pendingCount,
        ),
      );
      return;
    }

    final currentLimit = state.contacts.length > ApiConstants.defaultPageSize
        ? state.contacts.length
        : ApiConstants.defaultPageSize;
    final result = await _getContacts(limit: currentLimit, skip: 0);
    emit(
      state.copyWith(
        status: ContactsStatus.loaded,
        contacts: result.contacts,
        hasMore: result.hasMore,
        pendingSyncCount: pendingCount,
      ),
    );
  }

  @override
  Future<void> close() {
    _searchDebounce?.cancel();
    _connectivitySubscription?.cancel();
    _syncSubscription?.cancel();
    return super.close();
  }
}
