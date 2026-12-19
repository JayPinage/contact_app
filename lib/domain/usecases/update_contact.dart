import '../entities/contact.dart';
import '../repositories/contact_repository.dart';

class UpdateContact {
  final ContactRepository repository;

  const UpdateContact(this.repository);

  Future<Contact> call(Contact contact) {
    return repository.updateContact(contact);
  }
}
