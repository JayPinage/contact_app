import '../entities/contact.dart';
import '../repositories/contact_repository.dart';

class CreateContact {
  final ContactRepository repository;

  const CreateContact(this.repository);

  Future<Contact> call({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    String? company,
    String? jobTitle,
    String? address,
  }) {
    return repository.createContact(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      company: company,
      jobTitle: jobTitle,
      address: address,
    );
  }
}
