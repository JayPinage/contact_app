import 'package:assisgnment/data/models/contact_model.dart';
import 'package:assisgnment/domain/entities/contact.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ContactModel', () {
    test('fromRemoteJson parses DummyJSON user payload correctly', () {
      final json = {
        'id': 1,
        'firstName': 'Emily',
        'lastName': 'Johnson',
        'email': 'emily.johnson@x.dummyjson.com',
        'phone': '+81 965-431-3024',
        'image': 'https://dummyjson.com/icon/emilys/128',
        'company': {
          'name': 'Dooley, Kozey and Cronin',
          'title': 'Sales Manager',
        },
        'address': {
          'address': '626 Main Street',
          'city': 'Phoenix',
          'state': 'Mississippi',
        },
      };

      final model = ContactModel.fromRemoteJson(json);

      expect(model.localId, 'remote_1');
      expect(model.remoteId, 1);
      expect(model.firstName, 'Emily');
      expect(model.lastName, 'Johnson');
      expect(model.email, 'emily.johnson@x.dummyjson.com');
      expect(model.phone, '+81 965-431-3024');
      expect(model.company, 'Dooley, Kozey and Cronin');
      expect(model.jobTitle, 'Sales Manager');
      expect(model.address, '626 Main Street, Phoenix, Mississippi');
      expect(model.syncStatus, SyncStatus.synced);
    });

    test('toDbMap and fromDbMap round-trip accurately', () {
      final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final model = ContactModel(
        localId: 'local_123',
        remoteId: 209,
        firstName: 'Ada',
        lastName: 'Lovelace',
        email: 'ada@example.com',
        phone: '+1 555-0100',
        company: 'Analytical Engine',
        jobTitle: 'Mathematician',
        address: 'London',
        syncStatus: SyncStatus.pending,
        isDeleted: false,
        updatedAt: now,
      );

      final dbMap = model.toDbMap();
      final decoded = ContactModel.fromDbMap(dbMap);

      expect(decoded, model);
    });
  });
}
