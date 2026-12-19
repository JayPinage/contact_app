import '../repositories/contact_repository.dart';

class DeleteContact {
  final ContactRepository repository;

  const DeleteContact(this.repository);

  Future<void> call(String localId) {
    return repository.deleteContact(localId);
  }
}
