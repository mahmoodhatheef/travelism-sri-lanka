import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/travel_options.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/destination_provider.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/sync_provider.dart';
import '../../../providers/trip_provider.dart';
import '../../sheets/trip_sheet.dart';
import '../../widgets/state_views.dart';
import '../../widgets/trip_card.dart';

/// My Trips -> "Trips" tab: saved trips with a status filter (READ).
/// Tapping a trip opens the trip bottom sheet (view / edit / status /
/// re-plan / delete). New trips are created in the Plan screen.
class TripsTab extends StatefulWidget {
  const TripsTab({super.key});

  @override
  State<TripsTab> createState() => _TripsTabState();
}

class _TripsTabState extends State<TripsTab> {
  /// null = all statuses.
  String? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final tripProvider = context.watch<TripProvider>();
    final expenses = context.watch<ExpenseProvider>();
    final destinations = context.watch<DestinationProvider>();
    final trips = tripProvider.byStatus(_statusFilter);

    Widget body;
    if (tripProvider.isLoading && tripProvider.trips.isEmpty) {
      body = const LoadingView(message: 'Loading your trips...');
    } else if (tripProvider.errorMessage != null &&
        tripProvider.trips.isEmpty) {
      body = ErrorState(
        message: tripProvider.errorMessage!,
        onRetry: tripProvider.load,
      );
    } else if (tripProvider.trips.isEmpty) {
      body = EmptyState(
        icon: Icons.luggage_outlined,
        title: 'No trips yet',
        message: 'Use the Smart Trip Planner to create a trip that fits '
            'your budget. Saved trips are available offline.',
        actionLabel: 'Plan a trip',
        onAction: () =>
            context.read<NavigationProvider>().goTo(NavigationProvider.plan),
      );
    } else {
      body = RefreshIndicator(
        // Pull down to sync with the cloud (works only when online).
        onRefresh: () => context.read<SyncProvider>().syncNow(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            _StatusFilter(
              selected: _statusFilter,
              onChanged: (value) => setState(() => _statusFilter = value),
            ),
            const SizedBox(height: 12),
            if (trips.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Text(
                  'No ${TripStatuses.label(_statusFilter ?? '').toLowerCase()} trips.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            for (final trip in trips)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TripCard(
                  trip: trip,
                  destinationName:
                      destinations.byId(trip.destinationId)?.name ??
                          'Sri Lanka',
                  imagePath: destinations.byId(trip.destinationId)?.image ?? '',
                  spent: expenses.totalSpentFor(trip.id),
                  onTap: () => showTripSheet(context, trip.id),
                ),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'plan-trip',
        onPressed: () =>
            context.read<NavigationProvider>().goTo(NavigationProvider.plan),
        backgroundColor: AppColors.charcoal,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add),
        label: const Text('Plan a trip'),
      ),
    );
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.selected, required this.onChanged});

  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: selected == null,
            onSelected: (_) => onChanged(null),
          ),
          for (final status in TripStatuses.all)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChoiceChip(
                label: Text(TripStatuses.label(status)),
                selected: selected == status,
                onSelected: (_) => onChanged(status),
              ),
            ),
        ],
      ),
    );
  }
}
