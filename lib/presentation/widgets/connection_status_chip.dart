import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/sync_provider.dart';

/// CUSTOM COMPONENT: live connection + sync indicator.
///
/// Shows "Online", "Offline", "Syncing..." or "3 pending". It watches
/// ConnectivityProvider and SyncProvider, so it updates by itself when
/// Wi-Fi/data changes or when queued changes are uploaded.
class ConnectionStatusChip extends StatelessWidget {
  const ConnectionStatusChip({super.key, this.onTap});

  /// Usually opens the Offline Travel Guide.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    final sync = context.watch<SyncProvider>();

    final IconData icon;
    final String label;
    if (!isOnline) {
      icon = Icons.cloud_off_outlined;
      label = sync.pendingCount > 0
          ? 'Offline · ${sync.pendingCount} pending'
          : 'Offline';
    } else if (sync.isSyncing) {
      icon = Icons.sync;
      label = 'Syncing...';
    } else if (sync.pendingCount > 0) {
      icon = Icons.cloud_upload_outlined;
      label = '${sync.pendingCount} pending';
    } else {
      icon = Icons.cloud_done_outlined;
      label = 'Online';
    }
    final foreground = isOnline ? AppColors.charcoal : AppColors.white;

    return Semantics(
      button: onTap != null,
      label: 'Connection status: $label',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isOnline ? AppColors.sageLight : AppColors.olive,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
