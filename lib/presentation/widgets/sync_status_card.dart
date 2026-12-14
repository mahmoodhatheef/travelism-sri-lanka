import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/sync_provider.dart';

/// Card explaining the current sync state with "Sync now" / "Retry"
/// buttons. Used by the Offline Travel Guide and Profile.
class SyncStatusCard extends StatelessWidget {
  const SyncStatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    final sync = context.watch<SyncProvider>();

    final String headline;
    if (!isOnline) {
      headline = 'You are offline';
    } else if (sync.isSyncing) {
      headline = 'Syncing your data...';
    } else if (sync.pendingCount > 0) {
      headline = '${sync.pendingCount} change(s) waiting to sync';
    } else {
      headline = 'Everything is synced';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isOnline ? AppColors.white : AppColors.olive,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DefaultTextStyle.merge(
        style:
            TextStyle(color: isOnline ? AppColors.charcoal : AppColors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isOnline
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_off_outlined,
                  color: isOnline ? AppColors.olive : AppColors.white,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    headline,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                if (sync.isSyncing)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isOnline
                  ? 'Last synced: ${Dates.relative(sync.lastSyncedAt)}'
                  : 'Your trips, expenses and favourites are saved on this '
                      'phone. Changes you make now will upload automatically '
                      'when you reconnect.',
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            if (sync.lastError != null && isOnline) ...[
              const SizedBox(height: 8),
              Text(
                sync.lastError!,
                style: const TextStyle(fontSize: 13, color: AppColors.error),
              ),
            ],
            if (sync.failedCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${sync.failedCount} change(s) could not be uploaded.',
                style: const TextStyle(fontSize: 13, color: AppColors.error),
              ),
            ],
            if (isOnline) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42)),
                    onPressed: sync.isSyncing ? null : sync.syncNow,
                    icon: const Icon(Icons.sync, size: 18),
                    label: const Text('Sync now'),
                  ),
                  if (sync.failedCount > 0)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42)),
                      onPressed: sync.isSyncing ? null : sync.retryFailed,
                      icon: const Icon(Icons.replay, size: 18),
                      label: const Text('Retry failed'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
