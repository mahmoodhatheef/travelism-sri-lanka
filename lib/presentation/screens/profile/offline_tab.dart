import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/culture_provider.dart';
import '../../../providers/destination_provider.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/favourite_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/trip_provider.dart';
import '../../sheets/destination_sheet.dart';
import '../../sheets/trip_sheet.dart';
import '../../widgets/culture_widgets.dart';
import '../../widgets/destination_list_tile.dart';
import '../../widgets/sync_status_card.dart';
import '../../widgets/trip_card.dart';

/// Profile -> "Offline" tab: OFFLINE TRAVEL GUIDE.
///
/// Everything here is read from the phone (SQLite + bundled guide), so it
/// opens without internet. It also explains honestly what needs a
/// connection, and shows the sync queue status with "Sync now".
class OfflineTab extends StatelessWidget {
  const OfflineTab({super.key});

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<TripProvider>().trips;
    final favouriteIds = context.watch<FavouriteProvider>().ids;
    final destinations = context.watch<DestinationProvider>();
    final expenses = context.watch<ExpenseProvider>();
    final guide = context.watch<CultureProvider>().guide;

    final favourites = [
      for (final id in favouriteIds)
        if (destinations.byId(id) != null) destinations.byId(id)!,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const SyncStatusCard(),
        const SizedBox(height: 16),
        const _AvailabilityCard(),
        const SizedBox(height: 20),
        _SectionTitle('Saved trips (${trips.length})'),
        if (trips.isEmpty)
          const _EmptyLine('No saved trips on this phone yet.'),
        for (final trip in trips)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TripCard(
              trip: trip,
              destinationName:
                  destinations.byId(trip.destinationId)?.name ?? 'Sri Lanka',
              imagePath: destinations.byId(trip.destinationId)?.image ?? '',
              spent: expenses.totalSpentFor(trip.id),
              onTap: () => showTripSheet(context, trip.id),
            ),
          ),
        const SizedBox(height: 10),
        _SectionTitle('Saved destinations (${favourites.length})'),
        if (favourites.isEmpty)
          const _EmptyLine(
              'Tap the heart on a destination to keep it handy here.'),
        for (final destination in favourites)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DestinationListTile(
              destination: destination,
              onTap: () => showDestinationSheet(context, destination.id),
            ),
          ),
        if (guide != null) ...[
          const SizedBox(height: 10),
          const _SectionTitle('Essential travel tips'),
          for (final item in guide.advice) GuideItemCard(item: item),
          const SizedBox(height: 6),
          EmergencyNumbersCard(contacts: guide.emergency),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context
                .read<NavigationProvider>()
                .setProfileTab(NavigationProvider.profileCulture),
            icon: const Icon(Icons.translate),
            label: const Text('Open the Local Culture Guide'),
          ),
        ],
      ],
    );
  }
}

/// Honest list of what works offline and what needs internet.
class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard();

  static const List<String> _offline = [
    'Browse all destinations, hidden gems and rainy-day ideas',
    'View, create, edit and delete trips and expenses',
    'Use the Smart Trip Planner',
    'Add and remove favourites',
    'Read the Local Culture Guide and phrases',
  ];

  static const List<String> _online = [
    'Signing in, registering and resetting your password',
    'Uploading your changes to the cloud (automatic when you reconnect)',
    'Seeing changes made on another phone',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Works without internet',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (final line in _offline)
            _Bullet(icon: Icons.check_circle_outline, text: line),
          const SizedBox(height: 10),
          const Text('Needs internet',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (final line in _online)
            _Bullet(icon: Icons.wifi_outlined, text: line),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.olive),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 13, height: 1.4))),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: const TextStyle(color: AppColors.textMuted)),
    );
  }
}
