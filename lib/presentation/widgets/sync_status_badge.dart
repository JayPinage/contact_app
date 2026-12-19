import 'package:material_ui/material_ui.dart';

import '../../domain/entities/contact.dart';

class SyncStatusBadge extends StatelessWidget {
  final SyncStatus status;
  final bool showSynced;

  const SyncStatusBadge({
    super.key,
    required this.status,
    this.showSynced = false,
  });

  @override
  Widget build(BuildContext context) {
    if (status == SyncStatus.synced && !showSynced) {
      return const SizedBox.shrink();
    }

    final (label, icon, bgColor, fgColor) = switch (status) {
      SyncStatus.synced => (
          'Synced',
          Icons.cloud_done_outlined,
          Colors.green.withValues(alpha: 0.12),
          Colors.green.shade800,
        ),
      SyncStatus.pending => (
          'Pending',
          Icons.schedule,
          Colors.orange.withValues(alpha: 0.15),
          Colors.orange.shade900,
        ),
      SyncStatus.failed => (
          'Failed',
          Icons.error_outline,
          Colors.red.withValues(alpha: 0.14),
          Colors.red.shade800,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
