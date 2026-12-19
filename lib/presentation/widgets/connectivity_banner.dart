import 'package:material_ui/material_ui.dart';

class ConnectivityBanner extends StatelessWidget {
  final bool isOnline;
  final int pendingSyncCount;
  final bool isSyncing;
  final VoidCallback onSyncTap;

  const ConnectivityBanner({
    super.key,
    required this.isOnline,
    required this.pendingSyncCount,
    required this.isSyncing,
    required this.onSyncTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isOnline && pendingSyncCount == 0 && !isSyncing) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final isOffline = !isOnline;

    final bgColor = isOffline
        ? colorScheme.errorContainer
        : colorScheme.secondaryContainer;
    final fgColor = isOffline
        ? colorScheme.onErrorContainer
        : colorScheme.onSecondaryContainer;

    final message = isOffline
        ? pendingSyncCount > 0
            ? 'Offline mode • $pendingSyncCount pending change${pendingSyncCount == 1 ? '' : 's'}'
            : 'Offline mode • Showing cached contacts'
        : isSyncing
            ? 'Syncing pending changes...'
            : '$pendingSyncCount change${pendingSyncCount == 1 ? '' : 's'} waiting to sync';

    return Material(
      color: bgColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(
              isOffline ? Icons.cloud_off : Icons.sync,
              size: 18,
              color: fgColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isOnline && pendingSyncCount > 0 && !isSyncing)
              TextButton(
                onPressed: onSyncTap,
                style: TextButton.styleFrom(
                  foregroundColor: fgColor,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Sync now'),
              ),
          ],
        ),
      ),
    );
  }
}
