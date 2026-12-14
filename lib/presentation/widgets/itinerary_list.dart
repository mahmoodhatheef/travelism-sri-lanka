import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../data/models/trip.dart';

/// Timeline-style list of itinerary days.
class ItineraryList extends StatelessWidget {
  const ItineraryList({super.key, required this.days});

  final List<ItineraryDay> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return const Text(
        'No itinerary yet.',
        style: TextStyle(color: AppColors.textMuted),
      );
    }
    return Column(
      children: [
        for (final day in days)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.sage,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    'D${day.day}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        Dates.display(day.date),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 6),
                      for (final activity in day.activities)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 7),
                                child: Icon(Icons.circle,
                                    size: 6, color: AppColors.olive),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(activity,
                                    style: const TextStyle(
                                        fontSize: 13, height: 1.4)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
