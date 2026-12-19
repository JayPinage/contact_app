import 'package:equatable/equatable.dart';

import '../../domain/entities/contact.dart';

enum ContactsStatus {
  initial,
  loading,
  loaded,
  error,
}

class ContactsState extends Equatable {
  final ContactsStatus status;
  final List<Contact> contacts;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isSubmitting;
  final bool isSyncing;
  final bool isOnline;
  final int pendingSyncCount;
  final String searchQuery;
  final String? errorMessage;
  final String? actionMessage;

  const ContactsState({
    this.status = ContactsStatus.initial,
    this.contacts = const [],
    this.hasMore = false,
    this.isLoadingMore = false,
    this.isSubmitting = false,
    this.isSyncing = false,
    this.isOnline = true,
    this.pendingSyncCount = 0,
    this.searchQuery = '',
    this.errorMessage,
    this.actionMessage,
  });

  bool get isSearching => searchQuery.trim().isNotEmpty;

  ContactsState copyWith({
    ContactsStatus? status,
    List<Contact>? contacts,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isSubmitting,
    bool? isSyncing,
    bool? isOnline,
    int? pendingSyncCount,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
    String? actionMessage,
    bool clearActionMessage = false,
  }) {
    return ContactsState(
      status: status ?? this.status,
      contacts: contacts ?? this.contacts,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSyncing: isSyncing ?? this.isSyncing,
      isOnline: isOnline ?? this.isOnline,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionMessage:
          clearActionMessage ? null : (actionMessage ?? this.actionMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        contacts,
        hasMore,
        isLoadingMore,
        isSubmitting,
        isSyncing,
        isOnline,
        pendingSyncCount,
        searchQuery,
        errorMessage,
        actionMessage,
      ];
}
