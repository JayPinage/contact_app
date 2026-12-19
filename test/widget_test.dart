import 'package:assisgnment/domain/entities/contact.dart';
import 'package:assisgnment/presentation/widgets/contact_list_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ContactListItem renders contact details and pending badge',
      (WidgetTester tester) async {
    final contact = Contact(
      localId: 'local_1',
      firstName: 'Ada',
      lastName: 'Lovelace',
      email: 'ada@example.com',
      phone: '+1 555-0199',
      syncStatus: SyncStatus.pending,
      updatedAt: DateTime(2026),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContactListItem(
            contact: contact,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('ada@example.com'), findsOneWidget);
    expect(find.text('+1 555-0199'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });
}
