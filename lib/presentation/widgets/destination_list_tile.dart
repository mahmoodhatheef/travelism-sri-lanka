import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/destination.dart';
import 'destination_image.dart';
import 'hidden_gem_badge.dart';

/// Compact destination row (photo + name + district + "from" price).
/// Used by Favourites, the Offline Guide and the Rainy Day Planner.
class DestinationListTile extends StatelessWidget {
  const DestinationListTile({
    super.key,
    required this.destination,
    required this.onTap,
    this.trailing,
    this.subtitle,
  });

  final Destination destination;
  final VoidCallback onTap;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: DestinationImage(
                  assetPath: destination.image,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      destination.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      subtitle ??
                          '${destination.district} · from '
                              '${Formatters.lkr(destination.costFor('budget').total)}/day',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                    ),
                    if (destination.isHiddenGem) ...[
                      const SizedBox(height: 4),
                      const HiddenGemBadge(),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
