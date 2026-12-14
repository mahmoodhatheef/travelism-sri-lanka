import 'package:flutter/material.dart';

import '../../core/constants/travel_options.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/trip.dart';
import 'destination_image.dart';

/// CUSTOM COMPONENT: summary card for a saved trip.
/// Shows photo, title, dates, status, budget usage bar and a cloud icon
/// when the trip still has changes waiting to sync.
class TripCard extends StatelessWidget {
  const TripCard({
    super.key,
    required this.trip,
    required this.destinationName,
    required this.imagePath,
    required this.spent,
    required this.onTap,
  });

  final Trip trip;
  final String destinationName;
  final String imagePath;
  final double spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = trip.budget <= 0 ? 0.0 : (spent / trip.budget);

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppTheme.softShadow,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 86,
                height: 96,
                child: DestinationImage(
                  assetPath: imagePath,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            trip.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (trip.isPendingSync)
                          const Tooltip(
                            message: 'Waiting to sync',
                            child: Icon(Icons.cloud_upload_outlined,
                                size: 18, color: AppColors.olive),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$destinationName · ${Dates.range(trip.startDate, trip.endDate)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 8),
                    StatusPill(status: trip.status),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0, 1).toDouble(),
                        minHeight: 6,
                        backgroundColor: AppColors.sageLight,
                        color: ratio > 1 ? AppColors.error : AppColors.olive,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${Formatters.lkr(spent)} of ${Formatters.lkr(trip.budget)} spent',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small coloured label for a trip status.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isActive = status == TripStatuses.ongoing;
    final isCancelled = status == TripStatuses.cancelled;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.sage
            : isCancelled
                ? AppColors.card
                : AppColors.sageLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(TripStatuses.icon(status), size: 12, color: AppColors.charcoal),
          const SizedBox(width: 4),
          Text(
            TripStatuses.label(status),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
