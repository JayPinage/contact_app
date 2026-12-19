import 'package:material_ui/material_ui.dart';

import '../../domain/entities/contact.dart';

class ContactAvatar extends StatelessWidget {
  final Contact contact;
  final double radius;

  const ContactAvatar({
    super.key,
    required this.contact,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasImage = contact.image != null && contact.image!.isNotEmpty;

    return CircleAvatar(
      radius: radius,
      backgroundColor: colorScheme.primaryContainer,
      foregroundImage: hasImage ? NetworkImage(contact.image!) : null,
      onForegroundImageError: hasImage ? (_, _) {} : null,
      child: Text(
        contact.initials,
        style: TextStyle(
          color: colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}
