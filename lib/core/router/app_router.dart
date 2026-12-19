import 'package:go_router/go_router.dart';

import '../../domain/entities/contact.dart';
import '../../presentation/screens/contact_detail_screen.dart';
import '../../presentation/screens/contact_form_screen.dart';
import '../../presentation/screens/contacts_list_screen.dart';

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: '/contacts',
    routes: [
      GoRoute(
        path: '/contacts',
        builder: (context, state) => const ContactsListScreen(),
      ),
      GoRoute(
        path: '/contacts/new',
        builder: (context, state) => const ContactFormScreen(),
      ),
      GoRoute(
        path: '/contacts/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final contact = state.extra as Contact?;
          return ContactDetailScreen(
            localId: id,
            initialContact: contact,
          );
        },
      ),
      GoRoute(
        path: '/contacts/:id/edit',
        builder: (context, state) {
          final contact = state.extra as Contact?;
          return ContactFormScreen(existingContact: contact);
        },
      ),
    ],
  );
}
