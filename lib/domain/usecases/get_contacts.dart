import '../repositories/contact_repository.dart';

class GetContacts {
  final ContactRepository repository;

  const GetContacts(this.repository);

  Future<PaginatedContactsResult> call({
    required int limit,
    required int skip,
    bool forceRefresh = false,
  }) {
    return repository.getContacts(
      limit: limit,
      skip: skip,
      forceRefresh: forceRefresh,
    );
  }
}
