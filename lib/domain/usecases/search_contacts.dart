import '../entities/contact.dart';
import '../repositories/contact_repository.dart';

class SearchContacts {
  final ContactRepository repository;

  const SearchContacts(this.repository);

  Future<List<Contact>> call(String query) {
    return repository.searchContacts(query);
  }
}
