import 'package:equatable/equatable.dart';

import '../../domain/entities/contact.dart';

abstract class ContactsEvent extends Equatable {
  const ContactsEvent();

  @override
  List<Object?> get props => [];
}

class LoadContacts extends ContactsEvent {
  final bool forceRefresh;

  const LoadContacts({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class LoadMoreContacts extends ContactsEvent {
  const LoadMoreContacts();
}

class SearchQueryChanged extends ContactsEvent {
  final String query;

  const SearchQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class SearchContactsSubmitted extends ContactsEvent {
  final String query;

  const SearchContactsSubmitted(this.query);

  @override
  List<Object?> get props => [query];
}

class CreateContactRequested extends ContactsEvent {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? company;
  final String? jobTitle;
  final String? address;

  const CreateContactRequested({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.company,
    this.jobTitle,
    this.address,
  });

  @override
  List<Object?> get props => [
        firstName,
        lastName,
        email,
        phone,
        company,
        jobTitle,
        address,
      ];
}

class UpdateContactRequested extends ContactsEvent {
  final Contact contact;

  const UpdateContactRequested(this.contact);

  @override
  List<Object?> get props => [contact];
}

class DeleteContactRequested extends ContactsEvent {
  final String localId;

  const DeleteContactRequested(this.localId);

  @override
  List<Object?> get props => [localId];
}

class SyncRequested extends ContactsEvent {
  const SyncRequested();
}

class RetryFailedSyncRequested extends ContactsEvent {
  const RetryFailedSyncRequested();
}

class ConnectivityChanged extends ContactsEvent {
  final bool isOnline;

  const ConnectivityChanged(this.isOnline);

  @override
  List<Object?> get props => [isOnline];
}

class SyncCompletedEvent extends ContactsEvent {
  const SyncCompletedEvent();
}

class ClearActionMessage extends ContactsEvent {
  const ClearActionMessage();
}
