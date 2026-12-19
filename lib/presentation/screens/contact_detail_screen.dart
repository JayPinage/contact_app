import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/contact.dart';
import '../bloc/contacts_bloc.dart';
import '../bloc/contacts_event.dart';
import '../bloc/contacts_state.dart';
import '../widgets/contact_avatar.dart';
import '../widgets/sync_status_badge.dart';

class ContactDetailScreen extends StatelessWidget {
  final String localId;
  final Contact? initialContact;

  const ContactDetailScreen({
    super.key,
    required this.localId,
    this.initialContact,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ContactsBloc, ContactsState>(
      builder: (context, state) {
        final contact = state.contacts
                .where((c) => c.localId == localId)
                .firstOrNull ??
            initialContact;

        if (contact == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Contact')),
            body: const Center(child: Text('Contact not found.')),
          );
        }

        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Contact Details'),
            actions: [
              IconButton(
                tooltip: 'Edit contact',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push(
                  '/contacts/${contact.localId}/edit',
                  extra: contact,
                ),
              ),
              IconButton(
                tooltip: 'Delete contact',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, contact),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.6),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            ContactAvatar(contact: contact, radius: 44),
                            const SizedBox(height: 16),
                            Text(
                              contact.fullName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (contact.jobTitle != null &&
                                contact.jobTitle!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                contact.jobTitle!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            SyncStatusBadge(
                              status: contact.syncStatus,
                              showSynced: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        children: [
                          _DetailTile(
                            icon: Icons.email_outlined,
                            label: 'Email',
                            value: contact.email,
                          ),
                          const Divider(height: 1),
                          _DetailTile(
                            icon: Icons.phone_outlined,
                            label: 'Phone',
                            value: contact.phone,
                          ),
                          if (contact.company != null &&
                              contact.company!.isNotEmpty) ...[
                            const Divider(height: 1),
                            _DetailTile(
                              icon: Icons.business_outlined,
                              label: 'Company',
                              value: contact.company!,
                            ),
                          ],
                          if (contact.address != null &&
                              contact.address!.isNotEmpty) ...[
                            const Divider(height: 1),
                            _DetailTile(
                              icon: Icons.location_on_outlined,
                              label: 'Address',
                              value: contact.address!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, Contact contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Contact'),
        content: Text('Are you sure you want to delete ${contact.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<ContactsBloc>().add(DeleteContactRequested(contact.localId));
      context.pop();
    }
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: theme.colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
