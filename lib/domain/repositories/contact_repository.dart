import '../entities/contact.dart';

class PaginatedContactsResult {
  final List<Contact> contacts;
  final bool hasMore;
  final int totalCount;

  const PaginatedContactsResult({
    required this.contacts,
    required this.hasMore,
    required this.totalCount,
  });
}

abstract class ContactRepository {
  Future<PaginatedContactsResult> getContacts({
    required int limit,
    required int skip,
    bool forceRefresh = false,
  });

  Future<List<Contact>> searchContacts(String query);

  Future<Contact?> getContactById(String localId);

  Future<Contact> createContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    String? company,
    String? jobTitle,
    String? address,
  });

  Future<Contact> updateContact(Contact contact);

  Future<void> deleteContact(String localId);

  Future<int> getPendingSyncCount();
}
